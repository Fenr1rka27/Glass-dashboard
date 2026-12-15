#!/usr/bin/env python3
"""Glass Widgets: one place to configure every Icy / Glass widget.

The UI is QML (Kirigami). This file is the backend:
  * finds the installed widget packages and their config schemas (main.xml)
  * asks plasmashell (D-Bus scripting) which widgets are placed and their values
  * writes changed settings to running widgets live (writeConfig + reloadConfig)
  * reads/writes the shared files in ~/.config/glass-widgets (theme, animations)
  * backs up / restores the whole setup to one JSON file
"""
import configparser
import json
import os
import shutil
import subprocess
import sys
import tempfile
import threading
import urllib.request
import zipfile
import xml.etree.ElementTree as ET
from pathlib import Path

from PySide6.QtCore import QObject, QUrl, Signal, Slot
from PySide6.QtDBus import QDBusConnection, QDBusInterface, QDBusMessage
from PySide6.QtGui import QFontDatabase, QGuiApplication, QIcon
from PySide6.QtQml import QQmlApplicationEngine

APP_DIR = Path(__file__).resolve().parent
SHARED_DIR = Path.home() / ".config" / "glass-widgets"
PLASMOID_DIRS = [
    Path.home() / ".local/share/plasma/plasmoids",
    Path("/usr/share/plasma/plasmoids"),
]
KCFG_NS = "{http://www.kde.org/standards/kcfg/1.0}"
SHARED_FILES = {"theme.json", "animations.json"}
# keys the widgets manage themselves (caches of the shared files): never shown or restored
INTERNAL_KEYS = {"themeCache", "animCache"}


def is_ours(plugin_id: str) -> bool:
    return plugin_id.startswith("com.fenr1r.") or plugin_id == "icy.dock"


def coerce(kind: str, value):
    """Turn a value from Plasma (or a backup) into the type the schema says."""
    if value is None:
        return None
    try:
        if kind == "Bool":
            return value if isinstance(value, bool) else str(value).lower() in ("true", "1")
        if kind in ("Int", "UInt"):
            return int(float(value))
        if kind == "Double":
            return float(value)
        if kind == "StringList":
            if isinstance(value, list):
                return [str(v) for v in value]
            return [v for v in str(value).split(",") if v]
        if kind == "Color":
            s = str(value)
            if "," in s and not s.startswith("#"):   # KConfig "r,g,b"
                parts = [int(p) for p in s.split(",")[:3]]
                return "#%02x%02x%02x" % tuple(parts)
            return s
        return str(value)
    except (TypeError, ValueError):
        return None


class Backend(QObject):
    error = Signal(str)
    sharedChanged = Signal(str)

    def __init__(self):
        super().__init__()
        self._schemas = {}

    # ---- packages and schemas -------------------------------------------
    def _packages(self):
        found = {}
        for base in PLASMOID_DIRS:
            if not base.is_dir():
                continue
            for d in sorted(base.iterdir()):
                meta = d / "metadata.json"
                if not meta.is_file():
                    continue
                try:
                    kp = json.loads(meta.read_text()).get("KPlugin", {})
                except (OSError, ValueError):
                    continue
                pid = kp.get("Id", d.name)
                if is_ours(pid) and pid not in found:   # user dir wins over /usr
                    found[pid] = (d, kp)
        return found

    def _schema(self, plugin_id):
        if plugin_id in self._schemas:
            return self._schemas[plugin_id]
        pkg = self._packages().get(plugin_id)
        entries = []
        if pkg:
            xml = pkg[0] / "contents/config/main.xml"
            try:
                root = ET.parse(xml).getroot()
                for group in root.iter(KCFG_NS + "group"):
                    for e in group.iter(KCFG_NS + "entry"):
                        key = e.get("name")
                        if key in INTERNAL_KEYS:
                            continue
                        d = e.find(KCFG_NS + "default")
                        kind = e.get("type", "String")
                        default = coerce(kind, (d.text or "") if d is not None else "")
                        entries.append({"group": group.get("name"), "key": key,
                                        "type": kind, "default": default})
            except (OSError, ET.ParseError) as ex:
                self.error.emit(f"Could not read settings list for {plugin_id}: {ex}")
        self._schemas[plugin_id] = entries
        return entries

    @Slot(result="QVariantList")
    def installed(self):
        out = []
        for pid, (path, kp) in sorted(self._packages().items(), key=lambda x: x[1][1].get("Name", "")):
            cats = []
            cfg = path / "contents/config/config.qml"
            if cfg.is_file():
                import re
                text = cfg.read_text()
                for block in re.findall(r"ConfigCategory\s*\{(.*?)\}", text, re.S):
                    name = re.search(r'name:\s*(?:i18n\()?"([^"]+)"', block)
                    icon = re.search(r'icon:\s*"([^"]+)"', block)
                    src = re.search(r'source:\s*"([^"]+)"', block)
                    if name and src:
                        cats.append({"name": name.group(1), "icon": icon.group(1) if icon else "configure",
                                     "source": QUrl.fromLocalFile(str(path / "contents/ui" / src.group(1))).toString()})
            out.append({"id": pid, "name": kp.get("Name", pid), "icon": kp.get("Icon", "plasma"),
                        "description": kp.get("Description", ""), "version": kp.get("Version", ""),
                        "categories": cats})
        return out

    @Slot(str, result="QVariantList")
    def schema(self, plugin_id):
        return self._schema(plugin_id)

    # ---- talking to plasmashell -------------------------------------------
    def _eval(self, script: str) -> str:
        iface = QDBusInterface("org.kde.plasmashell", "/PlasmaShell", "org.kde.PlasmaShell",
                               QDBusConnection.sessionBus())
        if iface.isValid():
            reply = iface.call("evaluateScript", script)
            if reply.type() == QDBusMessage.ReplyMessage:
                args = reply.arguments()
                return str(args[0]) if args else ""
            self.error.emit("Plasma refused the request: " + reply.errorMessage())
            return ""
        for tool in ("qdbus6", "qdbus"):   # fallback if QtDBus can't reach the bus
            try:
                return subprocess.run([tool, "org.kde.plasmashell", "/PlasmaShell",
                                       "org.kde.PlasmaShell.evaluateScript", script],
                                      capture_output=True, text=True, timeout=15).stdout
            except (OSError, subprocess.TimeoutExpired):
                continue
        self.error.emit("Can't reach Plasma (is plasmashell running?)")
        return ""

    @Slot(result="QVariantList")
    def instances(self):
        """Every one of our widgets placed on a desktop or panel, with its current values."""
        packages = self._packages()
        keys = {}
        for pid in packages:
            groups = {}
            for e in self._schema(pid):
                groups.setdefault(e["group"], []).append(e["key"])
            keys[pid] = groups
        script = """
var S = %s;
var out = [];
var cs = desktops().concat(panels());
for (var i = 0; i < cs.length; i++) {
    var c = cs[i];
    var ws = c.widgets();
    for (var j = 0; j < ws.length; j++) {
        var w = ws[j];
        var sch = S[w.type];
        if (!sch) continue;
        var v = {};
        for (var g in sch) {
            w.currentConfigGroup = [g];
            v[g] = {};
            for (var k = 0; k < sch[g].length; k++) {
                var val = w.readConfig(sch[g][k], null);
                if (val !== null && typeof val === "object" && !Array.isArray(val)) val = String(val);
                v[g][sch[g][k]] = val;
            }
        }
        w.currentConfigGroup = [];
        out.push({ id: w.id, type: w.type, containment: c.id,
                   inPanel: c.type === "org.kde.panel", screen: c.screen, values: v });
    }
}
print(JSON.stringify(out));
""" % json.dumps(keys)
        raw = self._eval(script).strip()
        try:
            items = json.loads(raw[raw.find("["):]) if "[" in raw else []
        except ValueError:
            self.error.emit("Unexpected answer from Plasma while listing widgets.")
            return []
        names = {pid: kp.get("Name", pid) for pid, (_, kp) in packages.items()}
        icons = {pid: kp.get("Icon", "plasma") for pid, (_, kp) in packages.items()}
        for it in items:
            schema = {(e["group"], e["key"]): e for e in self._schema(it["type"])}
            flat = {}
            for (g, k), e in schema.items():
                v = coerce(e["type"], it["values"].get(g, {}).get(k))
                flat[k] = e["default"] if v is None else v
            it["values"] = flat
            it["name"] = names.get(it["type"], it["type"])
            it["icon"] = icons.get(it["type"], "plasma")
        return items

    @Slot(int, str, "QVariantMap", result=bool)
    def writeConfig(self, applet_id, plugin_id, changes):
        """changes = {key: value}; groups come from the schema. Applied live."""
        if not changes:
            return True
        schema = {e["key"]: e for e in self._schema(plugin_id)}
        by_group = {}
        for key, value in changes.items():
            e = schema.get(key)
            if not e:
                continue
            v = coerce(e["type"], value)
            if v is not None:
                by_group.setdefault(e["group"], {})[key] = v
        script = """
var C = %s;
var done = false;
var cs = desktops().concat(panels());
for (var i = 0; i < cs.length && !done; i++) {
    var w = cs[i].widgetById(%d);
    if (!w) continue;
    for (var g in C) {
        w.currentConfigGroup = [g];
        for (var k in C[g]) w.writeConfig(k, C[g][k]);
    }
    w.currentConfigGroup = [];
    w.reloadConfig();
    done = true;
}
print(done ? "ok" : "missing");
""" % (json.dumps(by_group), int(applet_id))
        ok = "ok" in self._eval(script)
        if not ok:
            self.error.emit("That widget is no longer on the desktop. Refresh the list.")
        return ok

    @Slot(str, result=bool)
    def addWidget(self, plugin_id):
        script = 'var d = desktops(); if (d.length) { d[0].addWidget(%s); print("ok"); }' % json.dumps(plugin_id)
        return "ok" in self._eval(script)

    @Slot(int)
    def openInPlasma(self, applet_id):
        self._eval("""var cs = desktops().concat(panels());
for (var i = 0; i < cs.length; i++) { var w = cs[i].widgetById(%d); if (w) { w.showConfigurationInterface(); break; } }""" % int(applet_id))

    @Slot()
    def restartPlasma(self):
        subprocess.Popen(["systemctl", "--user", "restart", "plasma-plasmashell.service"])

    # ---- KWin window animations ------------------------------------------------
    # effect id -> enabled by default (when kwinrc has no entry)
    KWIN_DEFAULTS = {
        "scale": True, "glide": False, "fade": False, "fallapart": False,
        "squash": True, "magiclamp": False,
        "slide": True, "fadedesktop": False,
        "maximize": True, "fadingpopups": True, "slidingpopups": True,
        "wobblywindows": False, "dialogparent": True,
        # our own Glass Motion effects (kwin-effects/ in the repo)
        "glassmotion_pop": False, "glassmotion_dock": False, "glassmotion_drift": False,
    }
    # tunables of our effects: key -> default (stored in kwinrc [Effect-<id>])
    GLASS_EFFECT_CONFIG = {
        "glassmotion_pop": {"Duration": 320, "CloseDuration": 220, "InScale": 0.86, "OutScale": 0.92,
                            "Rise": 28, "Bouncy": True, "Frost": 0.25},
        "glassmotion_dock": {"Duration": 380, "Bouncy": True},
        "glassmotion_drift": {"Duration": 180, "Distance": 8},
    }

    def _kread(self, file, group, key, default=""):
        try:
            return subprocess.run(["kreadconfig6", "--file", file, "--group", group, "--key", key,
                                   "--default", str(default)], capture_output=True, text=True,
                                  timeout=5).stdout.strip()
        except (OSError, subprocess.TimeoutExpired):
            return str(default)

    def _kwrite(self, file, group, key, value):
        args = ["kwriteconfig6", "--file", file, "--group", group, "--key", key]
        if isinstance(value, bool):
            args += ["--type", "bool", "true" if value else "false"]
        else:
            args += [str(value)]
        subprocess.run(args, timeout=5)

    def _kwin(self, method, *args):
        iface = QDBusInterface("org.kde.KWin", "/Effects", "org.kde.kwin.Effects",
                               QDBusConnection.sessionBus())
        if iface.isValid():
            iface.call(method, *args)

    def _kwin_reconfigure(self):
        iface = QDBusInterface("org.kde.KWin", "/KWin", "org.kde.KWin", QDBusConnection.sessionBus())
        if iface.isValid():
            iface.call("reconfigure")

    @Slot(result="QVariantMap")
    def kwinState(self):
        state = {}
        for effect, default in self.KWIN_DEFAULTS.items():
            v = self._kread("kwinrc", "Plugins", effect + "Enabled", "true" if default else "false")
            state[effect] = v.lower() == "true"
        try:
            state["durationFactor"] = float(self._kread("kdeglobals", "KDE", "AnimationDurationFactor", 1) or 1)
        except ValueError:
            state["durationFactor"] = 1.0
        return state

    @Slot(str, bool)
    def setKwinEffect(self, effect, enabled):
        if effect not in self.KWIN_DEFAULTS:
            return
        try:
            self._kwrite("kwinrc", "Plugins", effect + "Enabled", bool(enabled))
        except (OSError, subprocess.TimeoutExpired) as ex:
            self.error.emit(f"Could not change {effect}: {ex}")
            return
        self._kwin("loadEffect" if enabled else "unloadEffect", effect)

    @Slot(str, result="QVariantMap")
    def effectConfig(self, effect):
        out = {}
        for key, default in self.GLASS_EFFECT_CONFIG.get(effect, {}).items():
            raw = self._kread("kwinrc", "Effect-" + effect, key, default)
            if isinstance(default, bool):
                out[key] = str(raw).lower() == "true"
            else:
                try:
                    out[key] = type(default)(float(raw))
                except ValueError:
                    out[key] = default
        return out

    @Slot(str, str, "QVariant")
    def setEffectConfig(self, effect, key, value):
        defaults = self.GLASS_EFFECT_CONFIG.get(effect, {})
        if key not in defaults:
            return
        default = defaults[key]
        value = bool(value) if isinstance(default, bool) else type(default)(float(value))
        try:
            self._kwrite("kwinrc", "Effect-" + effect, key, value)
        except (OSError, subprocess.TimeoutExpired) as ex:
            self.error.emit(f"Could not save {key}: {ex}")
            return
        self._kwin("reconfigureEffect", effect)

    @Slot(result=bool)
    def glassEffectsInstalled(self):
        base = Path.home() / ".local/share/kwin/effects"
        return all((base / e / "metadata.json").is_file() for e in self.GLASS_EFFECT_CONFIG)

    @Slot(float)
    def setWindowAnimationFactor(self, factor):
        """kdeglobals AnimationDurationFactor: 1 = normal, 0.5 = twice as fast, 0 = instant."""
        try:
            self._kwrite("kdeglobals", "KDE", "AnimationDurationFactor", round(max(0.0, factor), 3))
        except (OSError, subprocess.TimeoutExpired) as ex:
            self.error.emit(f"Could not change the animation speed: {ex}")
            return
        self._kwin_reconfigure()
        # tell running KDE apps too (KGlobalSettings::SettingsChanged, category style)
        msg = QDBusMessage.createSignal("/KGlobalSettings", "org.kde.KGlobalSettings", "notifyChange")
        msg.setArguments([3, 0])
        QDBusConnection.sessionBus().send(msg)


    # =========================================================================
    # Get widgets: our collection from GitHub
    # =========================================================================
    collectionReady = Signal("QVariantList")
    installFinished = Signal(bool, str)

    def _source(self):
        try:
            return json.loads((APP_DIR / "source.json").read_text())
        except (OSError, ValueError):
            return {"repo": "Fenr1rka27/Glass-dashboard", "branch": "main"}

    @staticmethod
    def _http(url, timeout=20):
        req = urllib.request.Request(url, headers={"User-Agent": "glass-widgets-app"})
        with urllib.request.urlopen(req, timeout=timeout) as r:
            return r.read()

    @Slot(result=str)
    def sourceLabel(self):
        src = self._source()
        return f"{src['repo']} ({src['branch']})"

    @Slot()
    def fetchCollection(self):
        threading.Thread(target=self._fetch_collection, daemon=True).start()

    def _fetch_collection(self):
        src = self._source()
        repo, branch = src["repo"], src["branch"]
        installed = {pid: kp.get("Version", "") for pid, (_, kp) in self._packages().items()}
        out = []
        try:
            listing = json.loads(self._http(f"https://api.github.com/repos/{repo}/contents/widgets?ref={branch}"))
            for entry in listing:
                if entry.get("type") != "dir":
                    continue
                folder = entry["name"]
                try:
                    meta = json.loads(self._http(
                        f"https://raw.githubusercontent.com/{repo}/{branch}/widgets/{folder}/metadata.json"))
                except (OSError, ValueError):
                    continue
                kp = meta.get("KPlugin", {})
                pid = kp.get("Id", folder)
                out.append({"folder": folder, "id": pid, "name": kp.get("Name", folder),
                            "description": kp.get("Description", ""), "icon": kp.get("Icon", "plasma"),
                            "remoteVersion": kp.get("Version", ""), "installedVersion": installed.get(pid, "")})
        except (OSError, ValueError) as ex:
            self.error.emit(f"Couldn't reach GitHub: {ex}")
        self.collectionReady.emit(out)

    @Slot("QVariantList")
    def installFromCollection(self, folders):
        threading.Thread(target=self._install_collection, args=([str(f) for f in folders],), daemon=True).start()

    def _install_collection(self, folders):
        src = self._source()
        url = f"https://codeload.github.com/{src['repo']}/zip/refs/heads/{src['branch']}"
        try:
            with tempfile.TemporaryDirectory(prefix="glass-widgets-") as tmp:
                archive = Path(tmp) / "src.zip"
                archive.write_bytes(self._http(url, timeout=120))
                root = Path(tmp) / "src"
                with zipfile.ZipFile(archive) as z:
                    for name in z.namelist():      # refuse paths that escape the folder
                        target = (root / name).resolve()
                        if not str(target).startswith(str(root.resolve())):
                            raise ValueError("unsafe path in download: " + name)
                    z.extractall(root)
                repo_dir = next(p for p in root.iterdir() if p.is_dir())
                subprocess.run([sys.executable, "-I", str(repo_dir / "build.py"), *folders],
                               cwd=repo_dir, check=True, capture_output=True, text=True, timeout=120)
                listed = subprocess.run(["kpackagetool6", "-t", "Plasma/Applet", "-l"],
                                        capture_output=True, text=True).stdout.split()
                done = []
                for folder in folders:
                    stage = repo_dir / "build" / "stage" / folder
                    pid = json.loads((stage / "metadata.json").read_text())["KPlugin"]["Id"]
                    mode = "-u" if pid in listed else "-i"
                    subprocess.run(["kpackagetool6", "-t", "Plasma/Applet", mode, str(stage)],
                                   check=True, capture_output=True, text=True, timeout=60)
                    done.append(folder)
            self._schemas.clear()
            self.installFinished.emit(True, "Installed " + ", ".join(done) +
                                      ". Restart Plasma if a widget was updated.")
        except (OSError, ValueError, StopIteration, subprocess.SubprocessError) as ex:
            detail = getattr(ex, "stderr", "") or str(ex)
            self.installFinished.emit(False, f"Install failed: {detail.strip()[:300]}")

    # =========================================================================
    # Icon themes
    # =========================================================================
    ICON_DIRS = [Path.home() / ".local/share/icons", Path.home() / ".icons", Path("/usr/share/icons")]
    PREVIEW_ICONS = ["folder", "user-home", "utilities-terminal", "internet-web-browser",
                     "preferences-system", "multimedia-audio-player", "accessories-text-editor", "user-trash"]

    def _ini(self, path):
        cp = configparser.ConfigParser(interpolation=None, strict=False)
        cp.optionxform = str
        try:
            cp.read(path, encoding="utf-8")
        except (configparser.Error, UnicodeDecodeError):
            pass
        return cp

    def _theme_preview(self, theme_dir, cp):
        dirs = [d.strip() for d in cp.get("Icon Theme", "Directories", fallback="").split(",") if d.strip()]
        dirs += [d.strip() for d in cp.get("Icon Theme", "ScaledDirectories", fallback="").split(",") if d.strip()]

        def rank(d):
            size = cp.get(d, "Size", fallback="0")
            kind = cp.get(d, "Type", fallback="")
            try:
                size = int(size)
            except ValueError:
                size = 0
            return (0 if kind == "Scalable" else 1, abs(size - 48), "@" in d)
        dirs.sort(key=rank)
        urls = []
        for name in self.PREVIEW_ICONS:
            for d in dirs:
                hit = next((theme_dir / d / (name + ext) for ext in (".svg", ".png")
                            if (theme_dir / d / (name + ext)).is_file()), None)
                if hit:
                    urls.append(QUrl.fromLocalFile(str(hit)).toString())
                    break
        return urls

    @Slot(result="QVariantList")
    def iconThemes(self):
        current = self._kread("kdeglobals", "Icons", "Theme", "breeze")
        seen, out = set(), []
        for base in self.ICON_DIRS:
            if not base.is_dir():
                continue
            for d in sorted(base.iterdir()):
                index = d / "index.theme"
                if d.name in seen or d.name in ("hicolor", "default", "locolor") or not index.is_file():
                    continue
                cp = self._ini(index)
                if not cp.has_section("Icon Theme") or cp.get("Icon Theme", "Hidden", fallback="false") == "true":
                    continue
                if not cp.get("Icon Theme", "Directories", fallback="").strip():
                    continue      # cursor-only themes
                seen.add(d.name)
                out.append({"id": d.name, "name": cp.get("Icon Theme", "Name", fallback=d.name),
                            "comment": cp.get("Icon Theme", "Comment", fallback=""),
                            "current": d.name == current, "user": str(base).startswith(str(Path.home())),
                            "preview": self._theme_preview(d, cp)})
        out.sort(key=lambda t: (not t["current"], t["name"].lower()))
        return out

    @Slot(str, result=bool)
    def applyIconTheme(self, theme_id):
        for tool in ("plasma-changeicons", "/usr/lib/plasma-changeicons", "/usr/libexec/plasma-changeicons"):
            exe = shutil.which(tool) or (tool if os.path.isfile(tool) else None)
            if exe:
                if subprocess.run([exe, theme_id], capture_output=True, timeout=30).returncode == 0:
                    return True
        try:   # fallback: write the setting and tell apps
            self._kwrite("kdeglobals", "Icons", "Theme", theme_id)
            for group in range(6):
                msg = QDBusMessage.createSignal("/KIconLoader", "org.kde.KIconLoader", "iconChanged")
                msg.setArguments([group])
                QDBusConnection.sessionBus().send(msg)
            return True
        except (OSError, subprocess.SubprocessError) as ex:
            self.error.emit(f"Could not change icons: {ex}")
            return False

    # =========================================================================
    # Terminal (Konsole)
    # =========================================================================
    KONSOLE_USER = Path.home() / ".local/share/konsole"
    KONSOLE_DIRS = [Path.home() / ".local/share/konsole", Path("/usr/share/konsole")]

    def _write_ini(self, cp, path):
        path.parent.mkdir(parents=True, exist_ok=True)
        tmp = path.with_suffix(path.suffix + ".tmp")
        with open(tmp, "w", encoding="utf-8") as f:
            cp.write(f, space_around_delimiters=False)
        os.replace(tmp, path)

    @staticmethod
    def _rgb(value):
        try:
            r, g, b = [int(float(x)) for x in str(value).split(",")[:3]]
            return "#%02x%02x%02x" % (r, g, b)
        except ValueError:
            return "#000000"

    @Slot(result="QVariantList")
    def colorSchemes(self):
        seen, out = set(), []
        for base in self.KONSOLE_DIRS:
            if not base.is_dir():
                continue
            for f in sorted(base.glob("*.colorscheme")):
                if f.stem in seen:
                    continue
                seen.add(f.stem)
                cp = self._ini(f)
                swatch = [self._rgb(cp.get("Color%d" % i, "Color", fallback="0,0,0")) for i in range(1, 7)]
                out.append({"id": f.stem, "name": cp.get("General", "Description", fallback=f.stem),
                            "background": self._rgb(cp.get("Background", "Color", fallback="0,0,0")),
                            "foreground": self._rgb(cp.get("Foreground", "Color", fallback="255,255,255")),
                            "swatch": swatch,
                            "opacity": float(cp.get("General", "Opacity", fallback="1") or 1),
                            "blur": cp.get("General", "Blur", fallback="false") == "true",
                            "user": base == self.KONSOLE_USER})
        out.sort(key=lambda x: x["name"].lower())
        return out

    @Slot(result="QVariantList")
    def monospaceFonts(self):
        return sorted({f for f in QFontDatabase.families() if QFontDatabase.isFixedPitch(f)})

    def _profile_path(self, name):
        return self.KONSOLE_USER / (name + ".profile")

    @Slot(result="QVariantMap")
    def terminalSettings(self):
        """Settings of the 'Glass' Konsole profile (created on first save)."""
        cp = self._ini(self._profile_path("Glass"))
        font = cp.get("Appearance", "Font", fallback="").split(",")
        default_profile = self._kread("konsolerc", "Desktop Entry", "DefaultProfile", "")
        return {
            "exists": self._profile_path("Glass").is_file(),
            "isDefault": default_profile == "Glass.profile",
            "colorScheme": cp.get("Appearance", "ColorScheme", fallback="GlassTheme"),
            "fontFamily": font[0] if font and font[0] else "Hack",
            "fontSize": float(font[1]) if len(font) > 1 and font[1] else 11.0,
            "lineSpacing": int(cp.get("Appearance", "LineSpacing", fallback="0") or 0),
            "margin": int(cp.get("General", "TerminalMargin", fallback="12") or 12),
            "center": cp.get("General", "TerminalCenter", fallback="false") == "true",
            "cursorShape": int(cp.get("Cursor Options", "CursorShape", fallback="1") or 0),
            "blinking": cp.get("Terminal Features", "BlinkingCursorEnabled", fallback="true") == "true",
            "scrollbar": int(cp.get("Scrolling", "ScrollBarPosition", fallback="2") or 0),
        }

    @Slot("QVariantMap", result=bool)
    def saveTerminalSettings(self, s):
        path = self._profile_path("Glass")
        cp = self._ini(path)
        for sec in ("General", "Appearance", "Cursor Options", "Terminal Features", "Scrolling"):
            if not cp.has_section(sec):
                cp.add_section(sec)
        cp.set("General", "Name", "Glass")
        cp.set("General", "Parent", "FALLBACK/")
        cp.set("General", "TerminalMargin", str(int(s.get("margin", 12))))
        cp.set("General", "TerminalCenter", "true" if s.get("center") else "false")
        cp.set("Appearance", "ColorScheme", str(s.get("colorScheme", "GlassTheme")))
        family = str(s.get("fontFamily", "Hack")).replace(",", " ")
        size = float(s.get("fontSize", 11))
        cp.set("Appearance", "Font", f"{family},{size:g},-1,5,400,0,0,0,0,0,0,0,0,0,0,1")
        cp.set("Appearance", "LineSpacing", str(int(s.get("lineSpacing", 0))))
        cp.set("Cursor Options", "CursorShape", str(int(s.get("cursorShape", 1))))
        cp.set("Terminal Features", "BlinkingCursorEnabled", "true" if s.get("blinking") else "false")
        cp.set("Scrolling", "ScrollBarPosition", str(int(s.get("scrollbar", 2))))
        try:
            self._write_ini(cp, path)
            return True
        except OSError as ex:
            self.error.emit(f"Could not save the terminal profile: {ex}")
            return False

    @Slot(result=bool)
    def makeGlassProfileDefault(self):
        try:
            self._kwrite("konsolerc", "Desktop Entry", "DefaultProfile", "Glass.profile")
        except (OSError, subprocess.SubprocessError) as ex:
            self.error.emit(f"Could not set the default profile: {ex}")
            return False
        bus = QDBusConnection.sessionBus()
        for svc in bus.interface().registeredServiceNames().value() or []:
            if svc.startswith("org.kde.konsole"):
                for w in range(1, 10):
                    QDBusInterface(svc, f"/Windows/{w}", "org.kde.konsole.Window", bus).call(
                        "setDefaultProfile", "Glass")
        return True

    @Slot()
    def launchKonsole(self):
        subprocess.Popen(["konsole", "--profile", "Glass"], start_new_session=True)

    @Slot(str, float, bool, result=bool)
    def setSchemeOpacity(self, scheme_id, opacity, blur):
        """Opacity/blur live in the colour scheme; edit a user copy (system files stay untouched)."""
        user = self.KONSOLE_USER / (scheme_id + ".colorscheme")
        if not user.is_file():
            src = next((d / (scheme_id + ".colorscheme") for d in self.KONSOLE_DIRS
                        if (d / (scheme_id + ".colorscheme")).is_file()), None)
            if not src:
                return False
            user.parent.mkdir(parents=True, exist_ok=True)
            shutil.copy(src, user)
        cp = self._ini(user)
        if not cp.has_section("General"):
            cp.add_section("General")
        cp.set("General", "Opacity", "%.2f" % max(0.0, min(1.0, opacity)))
        cp.set("General", "Blur", "true" if blur else "false")
        try:
            self._write_ini(cp, user)
            return True
        except OSError as ex:
            self.error.emit(f"Could not save opacity: {ex}")
            return False

    @Slot("QVariantMap", float, bool, result=bool)
    def writeGlassScheme(self, colors, opacity, blur):
        """Generate GlassTheme.colorscheme from colours picked in QML (all "#rrggbb")."""
        def rgb(h):
            h = str(h).lstrip("#")[-6:]
            return "%d,%d,%d" % (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16))
        cp = configparser.ConfigParser(interpolation=None)
        cp.optionxform = str
        cp["General"] = {"Description": "Glass (from your theme)", "Opacity": "%.2f" % opacity,
                         "Blur": "true" if blur else "false", "Wallpaper": ""}
        cp["Background"] = {"Color": rgb(colors["background"])}
        cp["BackgroundIntense"] = {"Color": rgb(colors["background"])}
        cp["BackgroundFaint"] = {"Color": rgb(colors["background"])}
        cp["Foreground"] = {"Color": rgb(colors["foreground"])}
        cp["ForegroundIntense"] = {"Color": rgb(colors["foreground"]), "Bold": "true"}
        cp["ForegroundFaint"] = {"Color": rgb(colors["faint"])}
        for i in range(8):
            cp[f"Color{i}"] = {"Color": rgb(colors["ansi"][i])}
            cp[f"Color{i}Intense"] = {"Color": rgb(colors["ansiBright"][i])}
            cp[f"Color{i}Faint"] = {"Color": rgb(colors["ansi"][i])}
        try:
            self._write_ini(cp, self.KONSOLE_USER / "GlassTheme.colorscheme")
            return True
        except (OSError, KeyError, ValueError) as ex:
            self.error.emit(f"Could not write the Glass colour scheme: {ex}")
            return False

    # ---- shared files -----------------------------------------------------
    @Slot(str, result=str)
    def readShared(self, name):
        if name not in SHARED_FILES:
            return ""
        try:
            return (SHARED_DIR / name).read_text()
        except OSError:
            return ""

    @Slot(str, str, result=bool)
    def writeShared(self, name, text):
        if name not in SHARED_FILES:
            return False
        try:
            json.loads(text)
            SHARED_DIR.mkdir(parents=True, exist_ok=True)
            tmp = SHARED_DIR / (name + ".tmp")
            tmp.write_text(text)
            os.replace(tmp, SHARED_DIR / name)
            self.sharedChanged.emit(name)
            return True
        except (OSError, ValueError) as ex:
            self.error.emit(f"Could not save {name}: {ex}")
            return False

    @Slot(str, result="QVariantList")
    def pageKeys(self, url):
        """cfg_* properties a settings page declares (so we only pass ones it has)."""
        import re
        try:
            text = Path(QUrl(url).toLocalFile()).read_text()
        except OSError:
            return []
        return sorted(set(re.findall(r"property\s+(?:alias|[\w.]+)\s+cfg_(\w+)\s*[:\n]", text)))

    @Slot(result=str)
    def appCommonUrl(self):
        """Folder with the shared theme files (themes.js, configAppearance.qml)."""
        for candidate in (APP_DIR / "common", APP_DIR.parent / "common" / "ui"):
            if (candidate / "configAppearance.qml").is_file():
                return QUrl.fromLocalFile(str(candidate)).toString() + "/"
        return ""

    # ---- backup / restore ---------------------------------------------------
    @Slot(str, result=str)
    def backup(self, url):
        path = QUrl(url).toLocalFile() or url
        data = {
            "format": "glass-widgets-backup", "version": 1,
            "theme": self.readShared("theme.json"),
            "animations": self.readShared("animations.json"),
            "widgets": [{"type": w["type"], "id": w["id"], "values": w["values"]} for w in self.instances()],
        }
        try:
            Path(path).write_text(json.dumps(data, indent=2))
            return f"Saved {len(data['widgets'])} widgets, theme and animations to {path}"
        except OSError as ex:
            return f"Could not save: {ex}"

    @Slot(str, result=str)
    def restore(self, url):
        path = QUrl(url).toLocalFile() or url
        try:
            data = json.loads(Path(path).read_text())
            assert data.get("format") == "glass-widgets-backup"
        except (OSError, ValueError, AssertionError):
            return "That file isn't a Glass Widgets backup."
        for name, key in (("theme.json", "theme"), ("animations.json", "animations")):
            if data.get(key):
                self.writeShared(name, data[key])
        placed = self.instances()
        used, restored = set(), 0
        for saved in data.get("widgets", []):
            # same widget if it still exists, otherwise the next unused one of that type
            target = next((w for w in placed if w["id"] == saved["id"] and w["type"] == saved["type"]), None) \
                or next((w for w in placed if w["type"] == saved["type"] and w["id"] not in used), None)
            if not target:
                continue
            used.add(target["id"])
            values = {k: v for k, v in saved["values"].items() if k not in INTERNAL_KEYS}
            if self.writeConfig(target["id"], target["type"], values):
                restored += 1
        return f"Restored theme, animations and {restored} widget(s)."


I18N_JS = r"""(function () {
    function fmt(s, args, first) {
        return String(s).replace(/%(\d)/g, function (m, n) {
            var v = args[first + Number(n) - 1];
            return v === undefined ? m : v;
        });
    }
    return {
        i18n: function (s) { return fmt(s, arguments, 1); },
        i18nc: function (ctx, s) { return fmt(s, arguments, 2); },
        i18np: function (one, many, n) { return fmt(n == 1 ? one : many, arguments, 2); },
        i18ncp: function (ctx, one, many, n) { return fmt(n == 1 ? one : many, arguments, 3); }
    };
})()"""


def ensure_common():
    """Running from the repo: copy the shared theme files next to the app."""
    src = APP_DIR.parent / "common" / "ui"
    dst = APP_DIR / "common"
    if src.is_dir():
        dst.mkdir(exist_ok=True)
        for f in list(src.glob("*.js")) + [src / "configAppearance.qml"]:
            if f.is_file():
                (dst / f.name).write_bytes(f.read_bytes())


def main():
    ensure_common()
    app = QGuiApplication(sys.argv)
    app.setApplicationName("glass-widgets")
    app.setApplicationDisplayName("Glass Widgets")
    app.setDesktopFileName("glass-widgets")
    app.setWindowIcon(QIcon.fromTheme("preferences-desktop-theme-global"))
    os.environ.setdefault("QT_QUICK_CONTROLS_STYLE", "org.kde.desktop")

    engine = QQmlApplicationEngine()
    # widget settings pages call i18n(); provide a plain version (no translations)
    funcs = engine.evaluate(I18N_JS)
    for name in ("i18n", "i18nc", "i18np", "i18ncp"):
        engine.globalObject().setProperty(name, funcs.property(name))

    backend = Backend()
    engine.rootContext().setContextProperty("backend", backend)
    engine.load(QUrl.fromLocalFile(str(APP_DIR / "qml" / "Main.qml")))
    if not engine.rootObjects():
        sys.exit(1)
    sys.exit(app.exec())


if __name__ == "__main__":
    main()
