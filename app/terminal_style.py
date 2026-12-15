"""Glass terminal styling: Konsole, kitty, pixel art, Starship and fastfetch.

No Qt in here, so `glass-widgets --setup-terminal` runs from any shell.
The Glass Widgets app calls the same functions from its Terminal page.

Settings live in ~/.config/glass-widgets/terminal.json. Every file we replace
is backed up once next to itself as <name>.bak-glass.
"""
import configparser
import json
import os
import math
import random
import shutil
import struct
import subprocess
import zlib
from pathlib import Path

HOME = Path.home()
SHARED_DIR = HOME / ".config" / "glass-widgets"
SETTINGS_FILE = SHARED_DIR / "terminal.json"
PIXEL_DIR = SHARED_DIR / "pixel"
KONSOLE_USER = HOME / ".local/share/konsole"
KITTY_DIR = HOME / ".config" / "kitty"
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
    "cursorTrail": True,    # kitty's animated cursor trail
    "pixelLogo": "cat",     # fastfetch logo in kitty: cat, crystal, none, or a PNG path
    "pixelBackground": True,  # pixel-art scene behind the text in kitty
    "pixelScene": "mountains",
    "backgroundTint": 0.6,  # how much the scene fades into the background colour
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
    cp = configparser.ConfigParser(interpolation=None, strict=False)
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
    """Read any Konsole colour scheme so kitty can wear the same colours."""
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
    cfg = HOME / ".config" / "konsolerc"
    if shutil.which("kwriteconfig6"):
        subprocess.run(["kwriteconfig6", "--file", "konsolerc", "--group", "Desktop Entry",
                        "--key", "DefaultProfile", "Glass.profile"], check=False)
    else:
        cp = _ini(cfg)
        if not cp.has_section("Desktop Entry"):
            cp.add_section("Desktop Entry")
        cp.set("Desktop Entry", "DefaultProfile", "Glass.profile")
        _write_ini(cp, cfg)


# ---------------------------------------------------------------------------
# kitty
# ---------------------------------------------------------------------------
def kitty_present():
    return bool(shutil.which("kitty")) or KITTY_DIR.is_dir()


def write_kitty(s, pal):
    """~/.config/kitty/glass.conf, included from kitty.conf, then live reload."""
    shape = {0: "block", 1: "beam", 2: "underline"}.get(int(s.get("cursorShape", 1)), "beam")
    lines = [
        f"{MARK}: written by Glass Widgets (Terminal page). Edits here get replaced;",
        "# kitty.conf includes this file last.",
        "",
        f"font_family {pick_font(s)}",
        f"font_size {float(s.get('fontSize', 11)):g}",
        "modify_font cell_height %d%%" % (100 + int(s.get("lineSpacing", 0)) * 6),
        "",
        f"background_opacity {float(s.get('opacity', 0.78)):.2f}",
        "dynamic_background_opacity yes",
        f"background_blur {32 if s.get('blur', True) else 0}",
        f"window_padding_width {int(s.get('margin', 14))}",
        "placement_strategy %s" % ("center" if s.get("center") else "top-left"),
        "hide_window_decorations no",
        "",
        f"cursor_shape {shape}",
        "cursor_blink_interval %s" % ("0.6 ease-in-out" if s.get("blinking", True) else "0"),
        "cursor_trail %d" % (3 if s.get("cursorTrail", True) else 0),
        "cursor_trail_decay 0.08 0.3",
        f"cursor {pal['foreground']}",
        f"cursor_text_color {pal['background']}",
        "",
        "tab_bar_edge top",
        "tab_bar_style powerline",
        "tab_powerline_style round",
        f"active_tab_background {pal['accent']}",
        f"active_tab_foreground {pal['background']}",
        f"inactive_tab_background {pal['ansi'][0]}",
        f"inactive_tab_foreground {pal['foreground']}",
        f"tab_bar_background {pal['background']}",
        "",
        f"foreground {pal['foreground']}",
        f"background {pal['background']}",
        f"selection_foreground {pal['background']}",
        f"selection_background {pal['accent']}",
        f"url_color {pal['ansiBright'][6]}",
        f"active_border_color {pal['accent']}",
        f"inactive_border_color {pal['ansi'][0]}",
    ]
    for i in range(8):
        lines.append(f"color{i} {pal['ansi'][i]}")
        lines.append(f"color{i + 8} {pal['ansiBright'][i]}")
    if s.get("pixelBackground"):
        scene = write_scene(s.get("pixelScene", "mountains"), pal)
        lines += ["", f"background_image {scene}", "background_image_layout cscaled",
                  "background_image_linear no",   # nearest-neighbour: pixels stay crisp
                  f"background_tint {float(s.get('backgroundTint', 0.6)):.2f}"]
    else:
        lines += ["", "background_image none"]
    _atomic_write(KITTY_DIR / "glass.conf", "\n".join(lines) + "\n")

    conf = KITTY_DIR / "kitty.conf"
    text = conf.read_text(encoding="utf-8") if conf.is_file() else ""
    # kitty has no trailing comments, so the marker sits on its own line.
    # Older versions wrote "include glass.conf  # ..." on one line; drop that.
    lines = [ln for ln in text.splitlines()
             if not ln.strip().startswith("include glass.conf") and ln.strip() != MARK]
    if lines[-2:] != [MARK, "include glass.conf"]:
        if text and MARK not in text:
            _backup_once(conf)
        # last, so the app's choices win over older themes in kitty.conf
        _atomic_write(conf, "\n".join(lines + [MARK, "include glass.conf"]) + "\n")
    reload_kitty()


def reload_kitty():
    subprocess.run(["pkill", "-USR1", "-x", "kitty"], check=False,
                   stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)


# ---------------------------------------------------------------------------
# pixel art (pure Python PNG, no Pillow needed)
# ---------------------------------------------------------------------------
def write_png(path, w, h, pixels):
    """pixels: list of rows of (r, g, b, a)."""
    raw = b"".join(b"\x00" + b"".join(struct.pack("4B", *p) for p in row) for row in pixels)

    def chunk(tag, data):
        c = tag + data
        return struct.pack(">I", len(data)) + c + struct.pack(">I", zlib.crc32(c) & 0xffffffff)
    png = (b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 6, 0, 0, 0))
           + chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b""))
    path = Path(path)
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(png)
    return path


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


def write_logo(name, pal, scale=8):
    rows = SPRITES.get(name, SPRITES["cat"])
    cols = _sprite_colors(pal)
    w = max(len(r) for r in rows)
    pixels = []
    for r in rows:
        line = []
        for ch in r.ljust(w, "."):
            c = cols.get(ch)
            line.extend([(*[round(v) for v in c], 255) if c else (0, 0, 0, 0)] * scale)
        pixels.extend([line] * scale)
    return write_png(PIXEL_DIR / f"logo-{name}.png", w * scale, len(rows) * scale, pixels)


def write_scene(name, pal, w=320, h=180):
    """Night sky, aurora, icy mountains and pines, in the accent colours.
    kitty scales it up with nearest-neighbour, so it stays pixel art."""
    rnd = random.Random(27)
    acc = hex_to_rgb(pal["accent"])
    bg = hex_to_rgb(pal["background"])
    white = (255, 255, 255)
    sky_top, sky_bottom = mix(bg, (0, 0, 0), 0.35), mix(bg, acc, 0.35)
    bayer = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]
    img = [[None] * w for _ in range(h)]

    # banded, dithered sky
    bands = 7
    for y in range(h):
        t = y / (h - 1) * bands
        for x in range(w):
            k = int(t + bayer[y % 4][x % 4] / 16) / bands
            img[y][x] = mix(sky_top, sky_bottom, min(1.0, k))

    # aurora ribbon
    for x in range(w):
        cy = 46 + 10 * math.sin(x / 23) + 5 * math.sin(x / 9 + 1)
        for dy in range(-7, 8):
            y = int(cy + dy)
            if 0 <= y < h and abs(dy) + bayer[y % 4][x % 4] / 4 < 7:
                k = 0.45 * (1 - abs(dy) / 8)
                img[y][x] = mix(img[y][x], lighter(acc, 1.4), k)

    # stars and a moon
    for _ in range(140):
        x, y = rnd.randrange(w), rnd.randrange(int(h * 0.55))
        img[y][x] = mix(img[y][x], white, rnd.choice((0.5, 0.8, 1.0)))
    mx, my = int(w * 0.8), 28
    for y in range(my - 10, my + 11):
        for x in range(mx - 10, mx + 11):
            d = (x - mx) ** 2 + (y - my) ** 2
            if d <= 100 and (x - mx - 4) ** 2 + (y - my + 3) ** 2 > 64:
                img[y][x] = mix(white, acc, 0.15)

    # mountain ranges (back to front): sharp peaks, lit from the left, snow caps
    def ranges(seed, count, base, tall):
        r = random.Random(seed)
        return [(r.uniform(-20, w + 20), base - r.uniform(tall * 0.4, tall), r.uniform(0.55, 0.95))
                for _ in range(count)]
    layers = [(3, 6, 118, 70, mix(bg, acc, 0.5), 12), (7, 7, 140, 52, mix(bg, acc, 0.32), 9),
              (11, 9, 168, 30, mix(bg, (0, 0, 0), 0.25), 5)]
    for seed, count, base, tall, col, cap in layers:
        peaks = ranges(seed, count, base, tall)
        lit, shade = mix(col, white, 0.12), mix(col, (0, 0, 0), 0.18)
        snow_lit, snow_shade = mix(white, acc, 0.12), mix(white, acc, 0.45)
        for x in range(w):
            best = min(peaks, key=lambda p: p[1] + abs(x - p[0]) * p[2])
            top = int(best[1] + abs(x - best[0]) * best[2])
            left = x < best[0]
            for y in range(max(0, top), h):
                below_peak = y - best[1]
                jag = (x * 7 + seed * 13) % 5
                if below_peak < cap + jag and y < base - 4:
                    img[y][x] = snow_lit if left else snow_shade
                else:
                    img[y][x] = lit if left else shade

    # pines on the front hill
    for _ in range(18):
        tx = rnd.randrange(w)
        ty = h - rnd.randrange(4, 22)
        th = rnd.randrange(10, 20)
        dark = mix(bg, (0, 0, 0), 0.45)
        for i in range(th):
            half = i // 3 + 1
            for x in range(tx - half, tx + half + 1):
                y = ty - th + i
                if 0 <= x < w and 0 <= y < h:
                    img[y][x] = mix(white, acc, 0.25) if (i % 4 == 0 and abs(x - tx) == half) else dark

    pixels = [[(*[round(v) for v in c], 255) for c in row] for row in img]
    return write_png(PIXEL_DIR / f"scene-{name}.png", w, h, pixels)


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
    text_cfg = dict(base, logo={"type": "auto", "color": {"1": key, "2": key},
                                "padding": {"top": 1, "left": 2, "right": 3}})
    FASTFETCH_DIR.mkdir(parents=True, exist_ok=True)
    _backup_once(FASTFETCH_DIR / "config.jsonc")
    _atomic_write(FASTFETCH_DIR / "config.jsonc",
                  f"// {MARK}: written by Glass Widgets\n" + json.dumps(text_cfg, indent=2, ensure_ascii=False) + "\n")

    # kitty can draw real images: pixel-art logo through the kitty graphics protocol
    logo = s.get("pixelLogo", "cat")
    if logo and logo != "none":
        src = Path(os.path.expanduser(logo)) if "/" in str(logo) else write_logo(logo, pal)
        kitty_cfg = dict(base, logo={"type": "kitty-direct", "source": str(src),
                                     "width": 22, "height": 11,
                                     "padding": {"top": 1, "left": 2, "right": 3}})
        _atomic_write(FASTFETCH_DIR / "glass-kitty.jsonc",
                      f"// {MARK}: written by Glass Widgets\n" + json.dumps(kitty_cfg, indent=2, ensure_ascii=False) + "\n")
    else:
        (FASTFETCH_DIR / "glass-kitty.jsonc").unlink(missing_ok=True)


# ---------------------------------------------------------------------------
# fish hook
# ---------------------------------------------------------------------------
def write_fish_hook(s):
    hook = FISH_DIR / "glass.fish"
    text = f"""{MARK}: written by Glass Widgets. Loaded from config.fish.
"""
    if s.get("fastfetch", True):
        text += """
# kitty shows the pixel-art logo, other terminals the text logo
if test "$TERM" = xterm-kitty; and test -f ~/.config/fastfetch/glass-kitty.jsonc
    function fastfetch --wraps fastfetch
        command fastfetch --config ~/.config/fastfetch/glass-kitty.jsonc $argv
    end
end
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
    if kitty_present():
        write_kitty(s, pal)
        done.append("kitty (glass.conf" + (", pixel-art background" if s.get("pixelBackground") else "") + ")")
    if s.get("starship", True):
        write_starship(pal)
        done.append("Starship prompt" + ("" if shutil.which("starship") else " (install starship to see it)"))
    if s.get("fastfetch", True):
        write_fastfetch(s, pal)
        done.append("fastfetch" + (" with pixel-art logo in kitty" if s.get("pixelLogo") not in (None, "", "none") else ""))
    write_fish_hook(s)
    save_settings(s)
    for d in done:
        log("  ✓ " + d)
    return done


def setup_terminal(argv=()):
    """`glass-widgets --setup-terminal`: the full glass terminal in one go."""
    s = load_settings()
    if "--no-pixel" in argv:
        s["pixelBackground"] = False
        s["pixelLogo"] = "none"
    s["colorScheme"] = "GlassTheme"
    if not s.get("fontFamily"):
        s["fontFamily"] = pick_font(s)
    print("Glass terminal:")
    apply(s, regenerate_scheme=True)
    make_konsole_default()
    print("  ✓ Konsole opens with the Glass profile")
    if pick_font(s) == "Hack":
        print("  ! No Nerd Font found. Icons need one:  sudo pacman -S ttf-jetbrains-mono-nerd")
    print("Open a new terminal window to see it.")
    return 0


if __name__ == "__main__":
    import sys
    raise SystemExit(setup_terminal(sys.argv[1:]))
