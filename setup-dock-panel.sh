#!/usr/bin/env bash
# Creates a NEW floating, centred bottom panel holding Icy Dock.
# Your existing panel is left alone: remove it yourself afterwards
# (right-click it > Show Panel Configuration > More Options > Delete Panel).
#
#   ./setup-panel.sh            -> panel 92 px tall (room for magnified icons)
#   ./setup-panel.sh 64         -> pill-height panel, little magnification headroom
set -euo pipefail
HEIGHT="${1:-92}"
read -r -d '' JS <<JSEOF || true
var p = new Panel;
p.location = "bottom";
p.height = ${HEIGHT};
p.alignment = "center";
try { p.lengthMode = "fit"; } catch (e) {}
try { p.floating = true; } catch (e) {}
p.hiding = "none";
p.addWidget("icy.dock");
JSEOF
if command -v qdbus6 >/dev/null; then Q=qdbus6; else Q=qdbus; fi
$Q org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "$JS"
echo "Panel created. See README 'Make the panel see-through' to hide the panel's own background."
