#!/usr/bin/env bash
# Installs the IP Camera bar widget for Omarchy and its streaming helper.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
id=asus.ipcam

need=()
command -v ffmpeg >/dev/null || need+=(ffmpeg)
command -v v4l2-ctl >/dev/null || need+=(v4l-utils)
modinfo v4l2loopback >/dev/null 2>&1 || need+=("v4l2loopback (e.g. linux-omarchy-v4l2loopback or v4l2loopback-dkms)")
((${#need[@]})) && echo "Missing: ${need[*]}" >&2

install -Dm755 "$here/bin/ipcam-webcam" "$HOME/.local/bin/ipcam-webcam"
mkdir -p "$HOME/.config/omarchy/plugins"
rm -rf "$HOME/.config/omarchy/plugins/$id"
cp -r "$here/plugin" "$HOME/.config/omarchy/plugins/$id"
omarchy plugin validate "$HOME/.config/omarchy/plugins/$id"
omarchy bar put "$id" --section right || true
echo "Installed. Click the camera icon in the bar."
