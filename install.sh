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

echo
echo "Add them via: right-click desktop -> Enter Edit Mode -> Add Widgets (search \"Icy\" or \"Glass\")"
if [ "$updated" = 1 ]; then
    echo "Some widgets were updated. Restart Plasma to load them:"
    echo "  systemctl --user restart plasma-plasmashell"
fi
