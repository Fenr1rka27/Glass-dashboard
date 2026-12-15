# Glass & Icy widgets for KDE Plasma 6

A set of desktop widgets in a frosted-glass style. **Each widget is separate**, so you can install only the ones you want and place each one anywhere on the desktop.

| Widget | What it does |
|---|---|
| **Glass Dashboard** | Clock, music player with album art, live equalizer (cava) and system stats in one card |
| **Icy Profile** | Your avatar, user@host, uptime, greeting, and Lock / Settings / Power buttons |
| **Icy Calendar** | Month calendar, today highlighted, browse months |
| **Icy Roman Clock** | Cookie-shaped analog clock with Roman numerals (I–XII or quarters) |
| **Icy Weather** | Current weather, feels-like, humidity, wind, high/low, sunrise/sunset (Open-Meteo, no API key) |
| **Icy World Clock** | Up to 6 cities with mini analog dials, handles daylight saving |
| **Icy Photo Frame** | Rounded picture tile: one image or a folder slideshow with crossfade |

## Style

Every widget has an **Appearance** tab with:

- **Icy frost** (light, the default) or **Dark glass**
- Accent color that **follows Plasma**. Set *System Settings → Colors → Accent color → From wallpaper* (or use kde-material-you-colors) and all widgets recolor to match your wallpaper. You can also pick your own color.
- Opacity, size, corner roundness, font, shine and shadow

## Install

Install everything from the repo:

```bash
git clone https://github.com/Fenr1rka27/Glass-dashboard.git
cd Glass-dashboard
./install.sh                 # all widgets
./install.sh icy-clock       # or just some
```

Or download single `.plasmoid` files from the Releases page:

```bash
kpackagetool6 -t Plasma/Applet -i icy-clock.plasmoid
```

Then right-click the desktop → **Enter Edit Mode → Add Widgets**, and search for **Icy** or **Glass**.

Glass Dashboard's equalizer needs: `sudo pacman -S --needed cava python-websockets qt6-websockets`

After updating widgets, restart Plasma: `systemctl --user restart plasma-plasmashell`

## Repo layout

```
widgets/<name>/     one folder per widget (metadata.json + contents/)
common/             shared icy style files, copied into each icy widget at build time
build.py            builds build/<name>.plasmoid for every widget
install.sh          builds, then installs or updates via kpackagetool6
```

## License

MIT
