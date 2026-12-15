"""Glass Konsole: colours, profile, window, Starship prompt and fastfetch.

No Qt in here, so `glass-widgets --setup-terminal` runs from any shell.
The Glass Widgets app calls the same functions from its Terminal page.

Settings live in ~/.config/glass-widgets/terminal.json. Every file we replace
is backed up once next to itself as <name>.bak-glass.
"""
import configparser
import json
import os
import re
import shutil
import subprocess
import sys
from pathlib import Path

HOME = Path.home()
SHARED_DIR = HOME / ".config" / "glass-widgets"
SETTINGS_FILE = SHARED_DIR / "terminal.json"
KONSOLE_USER = HOME / ".local/share/konsole"
FISH_DIR = HOME / ".config" / "fish"
FASTFETCH_DIR = HOME / ".config" / "fastfetch"
STARSHIP_FILE = HOME / ".config" / "starship.toml"
MARK = "# glass-widgets"
NERD_FONTS = ["JetBrainsMono Nerd Font", "JetBrainsMono NF", "FiraCode Nerd Font",
              "Hack Nerd Font", "CaskaydiaCove Nerd Font", "MesloLGS Nerd Font"]

DEFAULTS = {
    "opacity": 0.78,        # terminal background opacity
    "blur": True,           # blur what's behind it (KWin blur)
    "fontFamily": "",       # "" = first Nerd Font found, else Hack
    "fontSize": 11.0,
    "lineSpacing": 0,
    "margin": 14,
    "center": False,
    "cursorShape": 1,       # 0 block, 1 beam, 2 underline
    "blinking": True,
    "scrollbar": 2,         # Konsole: 0 left, 1 right, 2 hidden
    "colorScheme": "GlassTheme",
    "pixelLogo": "cat",     # fastfetch logo: cat, crystal, none (pixel art drawn with text blocks)
    "hideMenubar": True,
    "hideToolbars": True,
    "glassTabs": True,      # rounded glass tabs (Konsole tab bar style sheet)
    "tabsBottom": False,
    "defaultTerminal": True,  # Konsole is the terminal Plasma opens
    "starship": True,
    "fastfetch": True,
}


# ---------------------------------------------------------------------------
# small helpers
# ---------------------------------------------------------------------------
def load_settings():
    s = dict(DEFAULTS)
    try:
        s.update(json.loads(SETTINGS_FILE.read_text()))
    except (OSError, ValueError):
        pass
    return s


def save_settings(s):
    SHARED_DIR.mkdir(parents=True, exist_ok=True)
    data = {k: s.get(k, v) for k, v in DEFAULTS.items()}
    _atomic_write(SETTINGS_FILE, json.dumps(data, indent=2) + "\n")


def _atomic_write(path, text):
    path = Path(path)
    path.parent.mkdir(parents=True, exist_ok=True)
    tmp = path.with_name(path.name + ".tmp")
    tmp.write_text(text, encoding="utf-8")
    os.replace(tmp, path)


def _backup_once(path):
    """Keep the user's original file the first time we replace it."""
    path = Path(path)
    bak = path.with_name(path.name + ".bak-glass")
    if path.is_file() and not bak.exists():
        text = path.read_text(encoding="utf-8", errors="replace")
        if MARK not in text:
            shutil.copy2(path, bak)


def _ini(path):
    # "=" only: KDE keys can contain ":" (e.g. "1920x1080 screen: Width")
    cp = configparser.ConfigParser(interpolation=None, strict=False, delimiters=("=",))
    cp.optionxform = str
    try:
        cp.read(path, encoding="utf-8")
    except configparser.Error:
        pass
    return cp


def _write_ini(cp, path):
    path = Path(path)
    path.parent.mkdir(parents=True, exist_ok=True)
    tmp = path.with_name(path.name + ".tmp")
    with open(tmp, "w", encoding="utf-8") as f:
        cp.write(f, space_around_delimiters=False)
    os.replace(tmp, path)


def hex_to_rgb(h):
    h = str(h).strip().lstrip("#")
    if len(h) == 8:          # #aarrggbb (Qt) -> drop alpha
        h = h[2:]
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def rgb_to_hex(c):
    return "#%02x%02x%02x" % tuple(max(0, min(255, round(v))) for v in c[:3])


def mix(a, b, k):
    return tuple(a[i] + (b[i] - a[i]) * k for i in range(3))


def lighter(c, f):
    """Roughly QColor.lighter: scale brightness, keep hue."""
    m = max(c) or 1
    scale = min(f, 255 / m)
    out = tuple(v * scale for v in c)
    if f > scale:  # already at full brightness: blend towards white instead
        out = mix(out, (255, 255, 255), min(1.0, (f - scale) / 2))
    return out


def font_installed(family):
    try:
        out = subprocess.run(["fc-list", ":", "family"], capture_output=True, text=True, timeout=10).stdout
    except (OSError, subprocess.SubprocessError):
        return False
    names = {n.strip() for line in out.splitlines() for n in line.split(",")}
    return family in names


def pick_font(s):
    if s.get("fontFamily"):
        return s["fontFamily"]
    for f in NERD_FONTS:
        if font_installed(f):
            return f
    return "Hack"


# ---------------------------------------------------------------------------
# colours
# ---------------------------------------------------------------------------
def accent_color():
    """Accent of the shared Glass theme, else the Plasma accent colour."""
    try:
        theme = json.loads((SHARED_DIR / "theme.json").read_text())
    except (OSError, ValueError):
        theme = {}
    acc = theme.get("accent", "auto")
    if acc and acc != "auto":
        try:
            return hex_to_rgb(acc), theme
        except ValueError:
            pass
    kg = _ini(HOME / ".config" / "kdeglobals")
    for sec, key in (("General", "AccentColor"), ("Colors:Selection", "BackgroundNormal")):
        val = kg.get(sec, key, fallback="")
        try:
            r, g, b = [int(x) for x in val.split(",")[:3]]
            return (r, g, b), theme
        except ValueError:
            continue
    return (0x61, 0xaf, 0xef), theme


def glass_palette():
    """Dark, slightly accent-tinted palette with a 16-colour ANSI set."""
    accent, theme = accent_color()
    deep = (10, 18, 28)
    white = (255, 255, 255)
    if theme.get("dark"):
        try:
            bg = mix(hex_to_rgb(theme.get("surface", "#0f121a")), deep, 0.35)
        except ValueError:
            bg = mix(accent, deep, 0.86)
    else:
        bg = mix(accent, deep, 0.86)
    fg = mix(white, accent, 0.08)
    base = [None, (0xe0, 0x6c, 0x75), (0x98, 0xc3, 0x79), (0xe5, 0xc0, 0x7b),
            accent, (0xc6, 0x78, 0xdd), lighter(accent, 1.35), None]
    base[0] = mix(bg, white, 0.18)
    base[7] = mix(fg, bg, 0.15)
    bright = [mix(bg, white, 0.38)] + [lighter(c, 1.18) for c in base[1:]]
    return {
        "background": rgb_to_hex(bg), "foreground": rgb_to_hex(fg),
        "faint": rgb_to_hex(mix(fg, bg, 0.45)), "accent": rgb_to_hex(accent),
        "ansi": [rgb_to_hex(c) for c in base], "ansiBright": [rgb_to_hex(c) for c in bright],
    }


def konsole_scheme_path(scheme_id):
    for d in (KONSOLE_USER, Path("/usr/share/konsole")):
        p = d / (scheme_id + ".colorscheme")
        if p.is_file():
            return p
    return None


def palette_from_konsole(scheme_id):
    """Read any Konsole colour scheme so tabs, prompt and fastfetch match it."""
    p = konsole_scheme_path(scheme_id)
    if not p:
        return None
    cp = _ini(p)

    def col(sec, fallback):
        try:
            r, g, b = [int(float(x)) for x in cp.get(sec, "Color", fallback=fallback).split(",")[:3]]
            return "#%02x%02x%02x" % (r, g, b)
        except ValueError:
            return "#000000"
    bg, fg = col("Background", "0,0,0"), col("Foreground", "255,255,255")
    return {
        "background": bg, "foreground": fg,
        "faint": rgb_to_hex(mix(hex_to_rgb(fg), hex_to_rgb(bg), 0.45)),
        "accent": col("Color4", "97,175,239"),
        "ansi": [col(f"Color{i}", "128,128,128") for i in range(8)],
        "ansiBright": [col(f"Color{i}Intense", "128,128,128") for i in range(8)],
    }


# ---------------------------------------------------------------------------
# Konsole
# ---------------------------------------------------------------------------
def write_konsole_scheme(pal, opacity, blur, name="GlassTheme"):
    def rgb(h):
        return "%d,%d,%d" % hex_to_rgb(h)
    cp = configparser.ConfigParser(interpolation=None)
    cp.optionxform = str
    cp["General"] = {"Description": "Glass (from your theme)", "Opacity": "%.2f" % opacity,
                     "Blur": "true" if blur else "false", "Wallpaper": ""}
    for sec in ("Background", "BackgroundIntense", "BackgroundFaint"):
        cp[sec] = {"Color": rgb(pal["background"])}
    cp["Foreground"] = {"Color": rgb(pal["foreground"])}
    cp["ForegroundIntense"] = {"Color": rgb(pal["foreground"]), "Bold": "true"}
    cp["ForegroundFaint"] = {"Color": rgb(pal["faint"])}
    for i in range(8):
        cp[f"Color{i}"] = {"Color": rgb(pal["ansi"][i])}
        cp[f"Color{i}Intense"] = {"Color": rgb(pal["ansiBright"][i])}
        cp[f"Color{i}Faint"] = {"Color": rgb(pal["ansi"][i])}
    _write_ini(cp, KONSOLE_USER / (name + ".colorscheme"))


def write_konsole_profile(s):
    path = KONSOLE_USER / "Glass.profile"
    cp = _ini(path)
    for sec in ("General", "Appearance", "Cursor Options", "Terminal Features", "Scrolling"):
        if not cp.has_section(sec):
            cp.add_section(sec)
    cp.set("General", "Name", "Glass")
    cp.set("General", "Parent", "FALLBACK/")
    cp.set("General", "TerminalMargin", str(int(s.get("margin", 14))))
    cp.set("General", "TerminalCenter", "true" if s.get("center") else "false")
    cp.set("Appearance", "ColorScheme", str(s.get("colorScheme") or "GlassTheme"))
    family = pick_font(s).replace(",", " ")
    cp.set("Appearance", "Font", f"{family},{float(s.get('fontSize', 11)):g},-1,5,400,0,0,0,0,0,0,0,0,0,0,1")
    cp.set("Appearance", "LineSpacing", str(int(s.get("lineSpacing", 0))))
    cp.set("Cursor Options", "CursorShape", str(int(s.get("cursorShape", 1))))
    cp.set("Terminal Features", "BlinkingCursorEnabled", "true" if s.get("blinking", True) else "false")
    cp.set("Scrolling", "ScrollBarPosition", str(int(s.get("scrollbar", 2))))
    _write_ini(cp, path)


def make_konsole_default():
    _set_konsolerc("Desktop Entry", "DefaultProfile", "Glass.profile")
    # Konsole can swap profiles with the light/dark system theme; use Glass for both
    _set_konsolerc("LightDarkTheme", "LightThemeProfile", "Glass")
    _set_konsolerc("LightDarkTheme", "DarkThemeProfile", "Glass")


def konsole_report():
    """One line on what Konsole will use, to spot a profile or scheme mix-up."""
    rc = _ini(HOME / ".config" / "konsolerc")
    prof = _ini(KONSOLE_USER / "Glass.profile")
    scheme_id = prof.get("Appearance", "ColorScheme", fallback="?")
    p = konsole_scheme_path(scheme_id)
    opacity = _ini(p).get("General", "Opacity", fallback="1") if p else "missing"
    return "default profile %s, colour scheme %s, opacity %s, sync with light/dark %s" % (
        rc.get("Desktop Entry", "DefaultProfile", fallback="none"), scheme_id, opacity,
        rc.get("LightDarkTheme", "SyncProfileWithSystemTheme", fallback="false"))


# ---------------------------------------------------------------------------
# Konsole window: menubar, toolbars, tabs, default terminal
# ---------------------------------------------------------------------------
STATE_FILE = HOME / ".local/state/konsolestaterc"   # KF6 keeps window state here
# QMainWindow.saveState() with Konsole's two toolbars (mainToolBar, sessionToolbar)
# hidden. Konsole restores it on start, so the toolbars stay away.
HIDDEN_TOOLBARS_STATE = ("AAAA/wAAAAD9AAAAAAAAAMgAAABkAAAABAAAAAQAAAAIAAAACPwAAAABAAAAAgAAAAIAAAAWAG0A"
                         "YQBpAG4AVABvAG8AbABCAGEAcgAAAAAA/////wAAAAAAAAAAAAAAHABzAGUAcwBzAGkAbwBuAFQA"
                         "bwBvAGwAYgBhAHIAAAAAEf////8AAAAAAAAAAA==")


def _set_ini(path, group, key, value):
    """Set (value) or remove (None) one key, keeping everything else."""
    if shutil.which("kwriteconfig6"):
        Path(path).parent.mkdir(parents=True, exist_ok=True)
        args = ["--delete"] if value is None else [str(value)]
        subprocess.run(["kwriteconfig6", "--file", str(path), "--group", group, "--key", key, *args],
                       check=False)
        return
    cp = _ini(path)
    if value is None:
        if cp.has_option(group, key):
            cp.remove_option(group, key)
            _write_ini(cp, path)
        return
    if not cp.has_section(group):
        cp.add_section(group)
    cp.set(group, key, str(value))
    _write_ini(cp, path)


def _set_konsolerc(group, key, value):
    _set_ini(HOME / ".config" / "konsolerc", group, key, value)


def konsole_running():
    return subprocess.run(["pgrep", "-x", "konsole"], stdout=subprocess.DEVNULL).returncode == 0


def tab_style_sheet(pal):
    bg, fg, acc = hex_to_rgb(pal["background"]), hex_to_rgb(pal["foreground"]), hex_to_rgb(pal["accent"])
    rgba = lambda c, a: "rgba(%d, %d, %d, %d)" % (*[round(v) for v in c], round(a * 255))
    return f"""/* {MARK}: Konsole tab bar */
QTabBar {{ background: transparent; }}
QTabBar::tab {{
    background: {rgba(mix(bg, (255, 255, 255), 0.10), 0.9)};
    color: {rgba(fg, 0.75)};
    border: 1px solid {rgba((255, 255, 255), 0.10)};
    border-radius: 10px;
    padding: 4px 14px;
    margin: 5px 3px;
    min-width: 7em;
}}
QTabBar::tab:hover:!selected {{
    background: {rgba(acc, 0.28)};
    color: {rgba(fg, 1)};
}}
QTabBar::tab:selected {{
    background: {rgba(acc, 0.9)};
    color: {rgba(bg, 1)};
    border: 1px solid {rgba(mix(acc, (255, 255, 255), 0.4), 1)};
}}
"""


def write_konsole_window(s, pal):
    _set_konsolerc("KonsoleWindow", "ShowMenuBarByDefault", "false" if s.get("hideMenubar") else "true")
    _backup_once(HOME / ".config" / "konsolerc")
    state = HIDDEN_TOOLBARS_STATE if s.get("hideToolbars") else None
    for path in (STATE_FILE, HOME / ".config" / "konsolerc"):
        if path.is_file() or state:
            _set_ini(path, "MainWindow", "State", state)
            _set_ini(path, "MainWindow", "MenuBar", "Disabled" if s.get("hideMenubar") else "Enabled")
    _set_konsolerc("TabBar", "TabBarPosition", "Bottom" if s.get("tabsBottom") else "Top")
    if s.get("glassTabs", True):
        css = SHARED_DIR / "konsole-tabs.css"
        _atomic_write(css, tab_style_sheet(pal))
        _set_konsolerc("TabBar", "TabBarUseUserStyleSheet", "true")
        _set_konsolerc("TabBar", "TabBarUserStyleSheetFile", "file://" + str(css))
    else:
        _set_konsolerc("TabBar", "TabBarUseUserStyleSheet", "false")


def window_after_konsole_closes():
    """Konsole saves its window layout when it closes and would undo ours,
    so a running Konsole gets the window settings once its last window closes."""
    if not konsole_running():
        return False
    already = subprocess.run(["pgrep", "-f", "terminal_style.py --wait-for-konsole"],
                             stdout=subprocess.DEVNULL).returncode == 0
    if already:
        return True
    subprocess.Popen([sys.executable, str(Path(__file__).resolve()), "--wait-for-konsole"],
                     start_new_session=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    return True


def _wait_for_konsole():
    import time
    for _ in range(4 * 3600):
        if not konsole_running():
            s = load_settings()
            write_konsole_window(s, current_palette(s))
            return 0
        time.sleep(1)
    return 1


def make_default_terminal():
    """Plasma (Dolphin "Open terminal", Ctrl+Alt+T, ...) opens Konsole."""
    for key, value in (("TerminalApplication", "konsole"), ("TerminalService", "org.kde.konsole.desktop")):
        if shutil.which("kwriteconfig6"):
            subprocess.run(["kwriteconfig6", "--file", "kdeglobals", "--group", "General",
                            "--key", key, value], check=False)
        else:
            cfg = HOME / ".config" / "kdeglobals"
            cp = _ini(cfg)
            if not cp.has_section("General"):
                cp.add_section("General")
            cp.set("General", key, value)
            _write_ini(cp, cfg)


# ---------------------------------------------------------------------------
# pixel art, drawn with "▀" half blocks in true colour: works in Konsole
# without any image protocol
# ---------------------------------------------------------------------------
# Sprites: '.' is transparent, other letters map to palette roles below.
SPRITES = {
    "cat": [
        "...o..........o.....",
        "..obo........obo....",
        "..obbo......obbo....",
        "..obpbo....obpbo....",
        "..obppboooobppbo....",
        ".obbbbbbbbbbbbbbo...",
        ".obhhbbbbbbbbbbbo...",
        "obhbbbbbbbbbbbbbbo..",
        "obbbeebbbbbbeebbbo..",
        "obbbewbbbbbbewbbbo..",
        "obccbbbbbppbbbccbo..",
        "obbbbbbobbobbbbbbo..",
        ".obbbbbbooobbbbbo...",
        ".oaaaaaaaaaaaaaao...",
        "..oassaaaaaaassao...",
        "..obbbbbbbbbbbbbo.o.",
        ".obbbbbbbbbbbbbbbobo",
        ".obsbbbbbbbbbbbsbobo",
        ".obsbbbbbbbbbbbsbob.",
        ".obbbbbbbbbbbbbbbbo.",
        "..obbobbbbbbbobbbo..",
        "...oo.ooooooo.ooo...",
    ],
    "crystal": [
        ".........o..........",
        "........oho.........",
        "...o...ohbso...o....",
        "..oho.ohbbsso.oho...",
        "..ohbsohbbbssohbso..",
        "...ohbshbbbssobso...",
        "....ohbhbbbsbbso....",
        ".....ohhbbbbsso.....",
        "..ooooohbbbbsoooooo.",
        ".ohhhhhhbbbbsssssso.",
        "..ooooohbbbbsoooooo.",
        ".....ohhbbbbsso.....",
        "....ohbhbbbsbbso....",
        "...ohbshbbbssobso...",
        "..ohbsohbbbssohbso..",
        "..oho.ohbbsso.oho...",
        "...o...ohbso...o....",
        "........oso.........",
        ".........o..........",
    ],
}


def _sprite_colors(pal):
    acc = hex_to_rgb(pal["accent"])
    white = (255, 255, 255)
    deep = hex_to_rgb(pal["background"])
    return {
        "o": mix(deep, acc, 0.25),          # outline
        "b": mix(white, acc, 0.28),          # body: icy white
        "h": white,                          # highlight
        "s": mix(white, acc, 0.62),          # shade
        "p": (0xf2, 0x9c, 0xb5),             # pink ears / nose
        "c": (0xf6, 0xb8, 0xc8),             # cheeks
        "e": mix(deep, acc, 0.1),            # eyes
        "w": white,                          # eye shine
        "a": acc,                            # scarf
    }


def write_logo(name, pal):
    """Returns (path, width, height) of an ANSI text file fastfetch prints as is."""
    rows = list(SPRITES.get(name, SPRITES["cat"]))
    cols = _sprite_colors(pal)
    w = max(len(r) for r in rows)
    rows = [r.ljust(w, ".") for r in rows]
    if len(rows) % 2:
        rows.append("." * w)
    out = []
    for top, bottom in zip(rows[0::2], rows[1::2]):
        line = ""
        for a, b in zip(top, bottom):
            ca, cb = cols.get(a), cols.get(b)
            if ca and cb:
                line += "\x1b[38;2;%d;%d;%dm\x1b[48;2;%d;%d;%dm▀\x1b[0m" % (*map(round, ca), *map(round, cb))
            elif ca:
                line += "\x1b[38;2;%d;%d;%dm▀\x1b[0m" % tuple(map(round, ca))
            elif cb:
                line += "\x1b[38;2;%d;%d;%dm▄\x1b[0m" % tuple(map(round, cb))
            else:
                line += " "
        out.append(line)
    path = SHARED_DIR / f"logo-{name}.ans"
    _atomic_write(path, "\n".join(out) + "\n")
    return path, w, len(out)


# ---------------------------------------------------------------------------
# Starship prompt
# ---------------------------------------------------------------------------
def write_starship(pal):
    L, R = "\ue0b6", "\ue0b4"   # rounded pill caps (Nerd Font)
    acc, bg = pal["accent"], pal["background"]
    ice = rgb_to_hex(mix(hex_to_rgb(acc), (255, 255, 255), 0.55))
    glass = rgb_to_hex(mix(hex_to_rgb(bg), (255, 255, 255), 0.14))
    text = f'''{MARK}: written by Glass Widgets. Your old file is starship.toml.bak-glass.
"$schema" = "https://starship.rs/config-schema.json"
palette = "glass"
add_newline = true
format = """
[{L}](fg:accent)$username[{R}](fg:accent) \\
[{L}](fg:ice)$directory[{R}](fg:ice) \\
$git_branch$git_status$fill$cmd_duration$python$nodejs$rust$time
$character"""

[palettes.glass]
accent = "{acc}"
ice = "{ice}"
glass = "{glass}"
deep = "{bg}"
text = "{pal['foreground']}"
red = "{pal['ansi'][1]}"
green = "{pal['ansi'][2]}"
yellow = "{pal['ansi'][3]}"

[username]
show_always = true
style_user = "bg:accent fg:deep bold"
style_root = "bg:accent fg:red bold"
format = "[\uf303 $user]($style)"

[directory]
style = "bg:ice fg:deep bold"
read_only_style = "bg:ice fg:red"
read_only = " \U000f033e"
format = "[\uf07c $path]($style)[$read_only]($read_only_style)"
truncation_length = 3
truncation_symbol = "…/"
home_symbol = "~"

[directory.substitutions]
"Downloads" = "\U000f01da "
"Pictures" = "\uf03e "
"Documents" = "\U000f0219 "

[git_branch]
symbol = "\ue0a0"
style = "fg:accent"
format = "[$symbol $branch]($style) "

[git_status]
style = "fg:yellow"
format = "[$all_status$ahead_behind]($style) "

[fill]
symbol = " "

[cmd_duration]
min_time = 1500
style = "fg:ice"
format = "[\uf252 $duration]($style) "

[python]
symbol = "\ue73c "
style = "fg:yellow"
format = "[$symbol$version]($style) "

[nodejs]
symbol = "\ue718 "
style = "fg:green"
format = "[$symbol$version]($style) "

[rust]
symbol = "\ue7a8 "
style = "fg:red"
format = "[$symbol$version]($style) "

[time]
disabled = false
time_format = "%H:%M"
style = "fg:text"
format = "[{L}](fg:glass)[\uf017 $time](bg:glass fg:text)[{R}](fg:glass)"

[character]
success_symbol = "[❯](bold fg:accent)"
error_symbol = "[❯](bold fg:red)"
vimcmd_symbol = "[❮](bold fg:green)"
'''
    _backup_once(STARSHIP_FILE)
    _atomic_write(STARSHIP_FILE, text)


# ---------------------------------------------------------------------------
# fastfetch
# ---------------------------------------------------------------------------
def write_fastfetch(s, pal):
    r, g, b = hex_to_rgb(pal["accent"])
    ir, ig, ib = [round(v) for v in mix((r, g, b), (255, 255, 255), 0.5)]
    key = f"38;2;{r};{g};{b}"
    modules = [
        "break",
        {"type": "title", "format": "{user-name-colored}{at-symbol-colored}{host-name-colored}"},
        {"type": "custom", "format": f"\u001b[38;2;{ir};{ig};{ib}m╭────────────────────────────╮"},
        {"type": "os", "key": " \uf303 ", "format": "{pretty-name}"},
        {"type": "kernel", "key": " \ue712 ", "format": "{release}"},
        {"type": "de", "key": " \uf108 "},
        {"type": "wm", "key": " \uf2d2 "},
        {"type": "shell", "key": " \uf489 "},
        {"type": "terminal", "key": " \ue795 "},
        {"type": "packages", "key": " \U000f03d6 "},
        {"type": "cpu", "key": " \uf2db ", "format": "{name}"},
        {"type": "gpu", "key": " \uf26c ", "format": "{name}"},
        {"type": "memory", "key": " \uf538 "},
        {"type": "uptime", "key": " \uf017 "},
        {"type": "custom", "format": f"\u001b[38;2;{ir};{ig};{ib}m╰────────────────────────────╯"},
        {"type": "colors", "symbol": "circle", "paddingLeft": 2},
    ]
    base = {
        "$schema": "https://github.com/fastfetch-cli/fastfetch/raw/dev/doc/json_schema.json",
        "display": {"separator": "  ", "color": {"keys": key, "title": key},
                    "key": {"width": 4}},
        "modules": modules,
    }
    logo = s.get("pixelLogo", "cat")
    if logo and logo != "none":
        path, w, h = write_logo(logo, pal)
        logo_cfg = {"type": "file-raw", "source": str(path), "width": w, "height": h,
                    "padding": {"top": 1, "left": 2, "right": 3}}
    else:
        logo_cfg = {"type": "auto", "color": {"1": key, "2": key},
                    "padding": {"top": 1, "left": 2, "right": 3}}
    FASTFETCH_DIR.mkdir(parents=True, exist_ok=True)
    _backup_once(FASTFETCH_DIR / "config.jsonc")
    _atomic_write(FASTFETCH_DIR / "config.jsonc",
                  f"// {MARK}: written by Glass Widgets\n"
                  + json.dumps(dict(base, logo=logo_cfg), indent=2, ensure_ascii=False) + "\n")
    (FASTFETCH_DIR / "glass-kitty.jsonc").unlink(missing_ok=True)  # from an older version


# ---------------------------------------------------------------------------
# fish hook
# ---------------------------------------------------------------------------
def write_fish_hook(s):
    hook = FISH_DIR / "glass.fish"
    text = f"""{MARK}: written by Glass Widgets. Loaded from config.fish.
"""
    if s.get("starship", True):
        text += """
if status is-interactive; and type -q starship
    starship init fish | source
end
"""
    _atomic_write(hook, text)
    cfg = FISH_DIR / "config.fish"
    current = cfg.read_text(encoding="utf-8") if cfg.is_file() else ""
    line = f"source ~/.config/fish/glass.fish  {MARK}"
    if line not in current:
        _backup_once(cfg)
        # appended last, so it wins over prompts set earlier in config.fish
        _atomic_write(cfg, current + ("" if current.endswith("\n") or not current else "\n") + line + "\n")


# ---------------------------------------------------------------------------
# entry points
# ---------------------------------------------------------------------------
def current_palette(s):
    if (s.get("colorScheme") or "GlassTheme") == "GlassTheme":
        return glass_palette()
    return palette_from_konsole(s["colorScheme"]) or glass_palette()


def apply(s=None, regenerate_scheme=False, log=print):
    """Write everything for the given settings. Returns a list of what changed."""
    s = dict(load_settings(), **(s or {}))
    done = []
    pal = current_palette(s)
    if regenerate_scheme or (s.get("colorScheme") == "GlassTheme" and not konsole_scheme_path("GlassTheme")):
        write_konsole_scheme(glass_palette(), float(s["opacity"]), bool(s["blur"]))
        done.append("Konsole Glass colour scheme")
    else:
        p = konsole_scheme_path(s["colorScheme"])
        if p:
            if p.parent != KONSOLE_USER:  # system schemes stay untouched; edit a user copy
                KONSOLE_USER.mkdir(parents=True, exist_ok=True)
                p = Path(shutil.copy(p, KONSOLE_USER / p.name))
            cp = _ini(p)
            if not cp.has_section("General"):
                cp.add_section("General")
            cp.set("General", "Opacity", "%.2f" % float(s["opacity"]))
            cp.set("General", "Blur", "true" if s["blur"] else "false")
            _write_ini(cp, p)
    write_konsole_profile(s)
    done.append("Konsole Glass profile")
    write_konsole_window(s, pal)
    done.append("Konsole window (%s)" % ", ".join(
        x for x, on in (("no menubar", s.get("hideMenubar")), ("no toolbars", s.get("hideToolbars")),
                        ("glass tabs", s.get("glassTabs"))) if on) or "standard")
    if s.get("defaultTerminal", True):
        make_default_terminal()
        done.append("Konsole is Plasma's terminal")
    if s.get("starship", True):
        write_starship(pal)
        done.append("Starship prompt" + ("" if shutil.which("starship") else " (install starship to see it)"))
    if s.get("fastfetch", True):
        write_fastfetch(s, pal)
        done.append("fastfetch" + (" with the pixel-art logo" if s.get("pixelLogo") not in (None, "", "none") else ""))
    write_fish_hook(s)
    save_settings(s)
    for d in done:
        log("  ✓ " + d)
    return done


def setup_terminal(argv=()):
    """`glass-widgets --setup-terminal`: the full glass terminal in one go."""
    s = load_settings()
    if "--no-pixel" in argv:
        s["pixelLogo"] = "none"
    s["colorScheme"] = "GlassTheme"
    if not s.get("fontFamily"):
        s["fontFamily"] = pick_font(s)
    print("Glass Konsole:")
    apply(s, regenerate_scheme=True)
    make_konsole_default()
    print("  ✓ Konsole opens with the Glass profile")
    print("    (" + konsole_report() + ")")
    if window_after_konsole_closes():
        print("  … Konsole is open: the window changes (toolbars, tabs) apply when you close it")
    if pick_font(s) == "Hack":
        print("  ! No Nerd Font found. Icons need one:  sudo pacman -S ttf-jetbrains-mono-nerd")
    print("Close every Konsole window, then open Konsole again.")
    return 0


if __name__ == "__main__":
    if "--wait-for-konsole" in sys.argv:
        raise SystemExit(_wait_for_konsole())
    raise SystemExit(setup_terminal(sys.argv[1:]))
