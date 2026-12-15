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
| **Icy Dock** | Floating taskbar dock for a panel: launcher, app search, pinned and running apps, clock, hover pop-up and launch bounce |

## Glass Widgets app

One window for everything: **Glass Widgets** appears in your app menu after `./install.sh` (or run `glass-widgets`). It needs PySide6 (`sudo pacman -S --needed pyside6`).

- **Widgets:** every Glass/Icy widget you've placed, with all of its settings. These are the same pages as Plasma's Configure window, and **changes apply live**. Widgets you've installed but not placed can be added to the desktop from here.
- **Theme:** edit the shared theme that all widgets follow.
- **Animations:** global on/off and speed, plus fine tuning: card fade-in and hover lift, button squish, smooth bars, photo crossfade, and for the dock the hover spring (stiffness and wobble), launch bounce (height and count), press squish, attention wiggle, pop in/out, width glide, clock flip and search popup slide. A live preview dock is included.
- **Get widgets:** install or update the Glass collection straight from GitHub, or browse the KDE Store for community widgets.
- **Icons:** switch the system icon theme, with a preview of each, and download new icon themes.
- **Terminal:** a Glass profile for Konsole. Pick a colour scheme or generate one from your theme, then set opacity and blur, font, padding, cursor and scrollbar, with a live preview.
- **Backup & restore:** your theme, animations and every widget's settings in one JSON file.

Animation settings are stored in `~/.config/glass-widgets/animations.json`. Widgets pick up changes within a few seconds.

## Glass Motion (custom window animations)

`./install.sh` also installs three KWin effects. Turn them on in **Glass Widgets → Animations → Windows**, where each one has its own tuning:

- **Icy Pop:** windows rise in with a soft overshoot and a frosted flash that clears, then sink and fade out when closed.
- **Into the dock:** minimized windows shrink and fly into their dock or taskbar icon, then spring back out when restored.
- **Drift:** menus, popups and tooltips fade in while drifting a few pixels.

They live in `kwin-effects/` as plain JavaScript KWin effects.

## Glass Konsole

One command gives Konsole the glass look: see-through blurred background,
colours from your theme, no menubar or toolbars, rounded glass tabs, a
Starship prompt and fastfetch with a pixel-art logo (drawn with text blocks,
so it needs no image support).

```sh
sudo pacman -S --needed starship fastfetch ttf-jetbrains-mono-nerd
glass-widgets --setup-terminal          # add --no-pixel for the plain text logo
```

Fine-tune it on the app's **Terminal** page. Files it replaces are kept as `*.bak-glass`.

## Themes

Every widget has a **Theme** tab:

- **Presets:** Icy, Dark Glass, Rosé, Matcha, Sunset, Nord and Midnight Purple.
- **Colour pickers** for background, accent, text and border, plus opacity, accent tint, corner roundness and font.
- **Advanced colours** for buttons, tiles, shadow, top shine and bottom glow.
- **Accent "from wallpaper":** leave the accent on auto and it follows Plasma's accent colour. Set *System Settings → Colors → Accent color → From wallpaper*, or use kde-material-you-colors, and everything recolours when you change the wallpaper.
- **Shared or per widget:** by default the theme applies to *all* widgets. It's saved to `~/.config/glass-widgets/theme.json` and every widget picks it up within a few seconds. Switch a widget to "This widget only" to give it its own look.
- **Share a theme:** *Copy theme code* gives you a `GW1:…` string. Paste it into *Import* on any machine.

### Adding a theme

Themes are plain objects in [`common/ui/themes.js`](common/ui/themes.js). Append one to `PRESETS`. Any key you leave out falls back to `DEFAULTS`:

```js
{ id: "sakura", name: "Sakura", surface: "#fff4f8", surfaceOpacity: 0.6,
  accent: "#f49ac1", text: "#4b1f33", border: "#ffffff", borderOpacity: 0.7 }
```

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

**Icy Dock** goes in a panel. `./setup-dock-panel.sh` creates a floating, centred bottom panel with it. Hiding the panel's own background needs Panel Colorizer: `paru -S plasma6-applets-panel-colorizer`. Add it to the panel and turn the panel background off.

Glass Dashboard's equalizer needs: `sudo pacman -S --needed cava python-websockets qt6-websockets`

After updating widgets, restart Plasma: `systemctl --user restart plasma-plasmashell`

## Repo layout

```
widgets/<name>/     one folder per widget (metadata.json + contents/)
common/             shared theme engine (themes.js, IcyStyle, theme editor), copied into each widget at build time
build.py            builds build/<name>.plasmoid for every widget
install.sh          builds, then installs or updates via kpackagetool6, and installs the Glass Widgets app
app/                Glass Widgets app (PySide6 + Kirigami QML)
```

## License

MIT
