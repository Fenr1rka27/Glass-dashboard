#!/usr/bin/env bash
# Build and install (or update) every widget in this repo.
# Usage: ./install.sh              -> all widgets
#        ./install.sh icy-clock    -> only the named ones
set -euo pipefail
cd "$(dirname "$0")"

python3 build.py "$@"

installed="$(kpackagetool6 -t Plasma/Applet -l 2>/dev/null || true)"
updated=0
for stage in build/stage/*/; do
    name="$(basename "$stage")"
    if [ "$#" -gt 0 ] && [[ ! " $* " =~ " $name " ]]; then
        continue
    fi
    id="$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["KPlugin"]["Id"])' "$stage/metadata.json")"
    if grep -qx "$id" <<<"$installed"; then
        kpackagetool6 -t Plasma/Applet -u "$stage" >/dev/null && echo "updated   $name"
        updated=1
    else
        kpackagetool6 -t Plasma/Applet -i "$stage" >/dev/null && echo "installed $name"
    fi
done

# ---- Glass Motion KWin effects ---------------------------------------------
if [ "$#" -eq 0 ] || [[ " $* " =~ " effects " ]]; then
    effects_installed="$(kpackagetool6 -t KWin/Effect -l 2>/dev/null || true)"
    for dir in kwin-effects/*/; do
        id="$(basename "$dir")"
        if grep -qx "$id" <<<"$effects_installed"; then
            kpackagetool6 -t KWin/Effect -u "$dir" >/dev/null && echo "updated   effect $id"
        else
            kpackagetool6 -t KWin/Effect -i "$dir" >/dev/null && echo "installed effect $id"
        fi
    done
    echo "  -> turn them on in Glass Widgets -> Animations -> Windows"
fi

# ---- Glass Widgets app ------------------------------------------------------
if [ "$#" -eq 0 ] || [[ " $* " =~ " app " ]]; then
    share="$HOME/.local/share/glass-widgets-app"
    mkdir -p "$share/qml" "$share/common" "$HOME/.local/bin" "$HOME/.local/share/applications"
    cp app/glass_widgets.py app/terminal_style.py "$share/"
    cp app/qml/*.qml "$share/qml/"
    cp common/ui/*.js common/ui/configAppearance.qml "$share/common/"
    # where the in-app "Get widgets" page downloads updates from
    branch="$(git rev-parse --abbrev-ref HEAD 2>/dev/null || echo main)"
    printf '{"repo": "Fenr1rka27/Glass-dashboard", "branch": "%s"}\n' "$branch" > "$share/source.json"
    printf '#!/bin/sh\nexec python3 "%s/glass_widgets.py" "$@"\n' "$share" > "$HOME/.local/bin/glass-widgets"
    chmod +x "$HOME/.local/bin/glass-widgets"
    ln -sf "$HOME/.local/bin/glass-widgets" "$HOME/.local/bin/glass-settings"   # old name still works
    sed "s|^Exec=.*|Exec=$HOME/.local/bin/glass-widgets|" app/glass-widgets.desktop \
        > "$HOME/.local/share/applications/glass-widgets.desktop"
    # clean up the old app name
    rm -rf "$HOME/.local/share/glass-settings" "$HOME/.local/share/applications/glass-settings.desktop"
    echo "installed Glass Widgets app (find it in your app menu)"
    if ! python3 -c "import PySide6" 2>/dev/null; then
        echo "  -> it needs PySide6:  sudo pacman -S --needed pyside6"
    fi
fi

echo
echo "Add them via: right-click desktop -> Enter Edit Mode -> Add Widgets (search \"Icy\" or \"Glass\")"
if [ "$updated" = 1 ]; then
    echo "Some widgets were updated. Restart Plasma to load them:"
    echo "  systemctl --user restart plasma-plasmashell"
fi
