# IP Camera → Webcam for Omarchy

A bar widget for [Omarchy](https://omarchy.org) that streams an RTSP IP camera
(Hikvision, Dahua/Amcrest, or any `rtsp://` address) into a virtual webcam, so
it can be picked as a camera in Zoom, Meet, Teams, or a browser. No OBS needed.

- **Left-click** the bar icon: panel with camera type, IP, port, user, password, Start / Stop
- **Right-click**: start or stop with the saved settings
- The icon lights up while streaming and is crossed out when stopped

## Install

Requirements: `ffmpeg`, `v4l-utils`, and the `v4l2loopback` kernel module.

```bash
git clone https://github.com/atasanbratan/omarchy-ipcam
cd omarchy-ipcam
./install.sh
```

## How it works

`bin/ipcam-webcam` runs ffmpeg from the RTSP stream into a v4l2loopback
device at 1280×720 / 30 fps (YUYV), restarting it if the camera drops out.

```bash
ipcam-webcam start 'rtsp://admin:p%23ss@192.168.1.64:554/Streaming/Channels/101'
ipcam-webcam status
ipcam-webcam stop
```

Stream paths used by the presets:

| Camera | Path |
|---|---|
| Hikvision main | `/Streaming/Channels/101` |
| Hikvision sub | `/Streaming/Channels/102` |
| Dahua / Amcrest | `/cam/realmonitor?channel=1&subtype=0` |

## Notes

- Only one program can feed the virtual webcam: stop OBS's Virtual Camera first.
- Close the video app before the first Start, so the webcam picks up the 1280×720 size.
- 720p is deliberate: Zoom on Linux stutters with a 1080p virtual camera.
- The panel saves the camera password in plain text in Omarchy's `shell.json`.
