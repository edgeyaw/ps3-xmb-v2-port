#!/usr/bin/env bash
# Compile the shader, install/upgrade the wallpaper plugin, and restart Plasma's shell so the
# new version loads (Plasma keeps already-loaded QML in memory).
set -euo pipefail
cd "$(dirname "$0")"
QSB=/usr/lib/qt6/bin/qsb
"$QSB" --glsl "100 es,120,150" --hlsl 50 --msl 12 -o package/contents/ui/xmb.frag.qsb shaders/xmb.frag
if kpackagetool6 -t Plasma/Wallpaper -s local.ps3xmbv2port >/dev/null 2>&1; then
    kpackagetool6 -t Plasma/Wallpaper -u package
else
    kpackagetool6 -t Plasma/Wallpaper -i package
fi
if [ "${1:-}" != "--no-restart" ]; then
    systemctl --user restart plasma-plasmashell
fi
echo "Installed. Pick \"PS3 XMB V2 (port)\" in Desktop and Wallpaper if it isn't already selected."
