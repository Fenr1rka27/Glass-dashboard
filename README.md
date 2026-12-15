# Glass Dashboard

A glassy desktop widget for KDE Plasma 6 with a clock, a music player with album art, live equalizer bars and system stats.

## Features

- **Clock and date**: large and light, 12 or 24-hour.
- **Music player**: works with any MPRIS player (Spotify, browsers, Elisa and others). Shows album art, title and artist, has play/pause/skip buttons, and the progress bar seeks when you click it.
- **Equalizer**: live bars driven by [cava](https://github.com/karlstav/cava). They use your Plasma accent color.
- **System stats**: CPU, NVIDIA GPU load and temperature, RAM, and usage for a disk you choose.
- You can turn each section on or off. Add the widget more than once to put sections in different places.

## Requirements

```bash
sudo pacman -S --needed cava python-websockets qt6-websockets
```

The GPU stats need the NVIDIA driver (`nvidia-smi`). Without it they show a dash.

## Install

```bash
git clone https://github.com/<your-username>/glass-dashboard.git
cd glass-dashboard
./install.sh
```

Then right-click the desktop, choose **Enter Edit Mode → Add Widgets**, search for **Glass Dashboard** and drag it onto the desktop.

To update, run `git pull && ./install.sh`, then restart Plasma:

```bash
systemctl --user restart plasma-plasmashell
```

To uninstall:

```bash
kpackagetool6 -t Plasma/Applet -r com.fenr1r.glassdash
```

## Settings

Right-click the widget and choose **Configure…** to set:

- which sections to show
- 12 or 24-hour clock
- number of equalizer bars (8–64)
- glass darkness
- the disk to monitor (default `/mnt/data`)

## How the equalizer works

QML can't read audio by itself. So the widget starts a small helper, `package/contents/code/cava_bridge.py`, which runs cava and streams the bar levels over a websocket on `127.0.0.1:47811`. The helper listens only on localhost. It runs cava only while the widget is connected and exits after two minutes with no widget connected.

## License

MIT
