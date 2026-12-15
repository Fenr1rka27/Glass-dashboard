#!/usr/bin/env bash
# Install or update the Glass Dashboard Plasma widget.
set -euo pipefail
cd "$(dirname "$0")"

ID="com.fenr1r.glassdash"

if kpackagetool6 -t Plasma/Applet -l 2>/dev/null | grep -qx "$ID"; then
    kpackagetool6 -t Plasma/Applet -u package
    echo "Updated. Restart Plasma to load the new version:"
    echo "  systemctl --user restart plasma-plasmashell"
else
    kpackagetool6 -t Plasma/Applet -i package
    echo "Installed. Add it via: right-click desktop → Enter Edit Mode → Add Widgets → Glass Dashboard"
fi

for dep in cava python3; do
    command -v "$dep" >/dev/null || echo "Note: '$dep' not found. Run: sudo pacman -S --needed cava python-websockets qt6-websockets"
done
