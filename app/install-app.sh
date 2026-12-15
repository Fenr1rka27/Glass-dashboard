#!/usr/bin/env bash
# Installs the Glass Widgets app and the Glass Motion window effects
# from the release bundle (glass-widgets-app.zip).
set -euo pipefail
cd "$(dirname "$0")"

share="$HOME/.local/share/glass-widgets-app"
mkdir -p "$share/qml" "$share/common" "$HOME/.local/bin" "$HOME/.local/share/applications"
cp glass_widgets.py terminal_style.py "$share/"
cp qml/*.qml "$share/qml/"
cp common/* "$share/common/"
printf '{"repo": "Fenr1rka27/Glass-dashboard", "branch": "main"}\n' > "$share/source.json"
printf '#!/bin/sh\nexec python3 "%s/glass_widgets.py" "$@"\n' "$share" > "$HOME/.local/bin/glass-widgets"
chmod +x "$HOME/.local/bin/glass-widgets"
sed "s|^Exec=.*|Exec=$HOME/.local/bin/glass-widgets|" glass-widgets.desktop \
    > "$HOME/.local/share/applications/glass-widgets.desktop"
echo "installed Glass Widgets app (find it in your app menu)"

installed="$(kpackagetool6 -t KWin/Effect -l 2>/dev/null || true)"
for dir in kwin-effects/*/; do
    id="$(basename "$dir")"
    if grep -qx "$id" <<<"$installed"; then
        kpackagetool6 -t KWin/Effect -u "$dir" >/dev/null && echo "updated   effect $id"
    else
        kpackagetool6 -t KWin/Effect -i "$dir" >/dev/null && echo "installed effect $id"
    fi
done

python3 -c "import PySide6" 2>/dev/null || echo "-> the app needs PySide6:  sudo pacman -S --needed pyside6"
echo "Widgets themselves: install the .plasmoid files, or use the app's Get widgets page."
