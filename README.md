# IP Camera → Webcam for Omarchy

Turn any RTSP IP camera into a webcam you can pick in Zoom, Google Meet, Teams or
any browser, from a button on the [Omarchy](https://omarchy.org) bar. You don't need OBS.

<img src="docs/panel.png" alt="The IP Camera panel open under the bar" width="380">

- **Works with any RTSP camera:** presets for Hikvision and Dahua/Amcrest, or paste any `rtsp://` address
- **One click:** left-click the bar icon for the panel, right-click to start or stop right away
- **Shows its state:** the icon lights up while streaming and is crossed out when stopped
- **Recovers by itself:** if the camera drops off the network, streaming starts again once the camera is back
- **Gentle on Zoom:** sends 1280×720 at 30 fps, which Zoom on Linux plays smoothly (1080p drops it to about 1 fps)
- **Clear errors:** a wrong password, wrong IP or busy webcam gets a plain message in the panel

## Requirements

- Omarchy (the widget runs in the Omarchy shell)
- `ffmpeg` and `v4l-utils`
- The `v4l2loopback` kernel module, which provides the virtual webcam

```bash
sudo pacman -S ffmpeg v4l-utils linux-omarchy-v4l2loopback   # or v4l2loopback-dkms for other kernels
```

Reboot after installing the module if your kernel was updated in the same session.

## Install

```bash
git clone https://github.com/atasanbratan/omarchy-ipcam
cd omarchy-ipcam
./install.sh
```

The installer copies the widget to `~/.config/omarchy/plugins/asus.ipcam/` and
the helper to `~/.local/bin/ipcam-webcam`, then puts the icon on the right side of the bar.

## Usage

1. Plug the camera into your network or laptop. Your computer needs an address on
   the camera's subnet. A new Hikvision camera sits at `192.168.1.64`, so give
   your wired connection an address such as `192.168.1.200/24`.
2. Click the camera icon in the bar.
3. Pick the **Camera type** and fill in **IP**, **User** and **Password**.
   Type the password exactly as it is. Characters like `#` or `@` are converted for you.
4. Press **Start** (or Enter in any field).
5. In Zoom, go to **Settings → Video → Camera** and choose the virtual camera. It's called
   **"OBS Virtual Camera"** if OBS loaded the module, or **"IP Camera"** if this tool did.

Your settings are remembered. Next time, **right-click** the icon to start or stop straight away.

### Camera presets

| Camera type | Stream path |
|---|---|
| Hikvision (main stream) | `/Streaming/Channels/101` |
| Hikvision (sub stream, lighter) | `/Streaming/Channels/102` |
| Dahua / Amcrest | `/cam/realmonitor?channel=1&subtype=0` |
| Other | the full `rtsp://user:pass@host:port/path` you type |

For other brands, look up the camera's RTSP address and use **Other**.

### Command line

The widget is a front end for `ipcam-webcam`, which also works on its own:

```bash
ipcam-webcam start 'rtsp://admin:p%23ss@192.168.1.64:554/Streaming/Channels/101'
ipcam-webcam status    # {"running":true,"device":"/dev/video2","name":"OBS Virtual Camera","error":""}
ipcam-webcam stop
```

On the command line, percent-encode special characters in the password yourself: `#` is `%23`, `@` is `%40`.

## Troubleshooting

| Problem | Fix |
|---|---|
| *"OBS is using the virtual webcam"* | Click **Stop Virtual Camera** in OBS, or close OBS. Only one program can feed the webcam. |
| Garbled picture: repeated tiles, a green band | The webcam is stuck at a size from an earlier session. Close every app using the camera, press **Stop** then **Start**. |
| Zoom shows about 1 frame per second | Something is sending 1080p. Use this tool's 720p, or set OBS's output resolution to 1280×720. In Zoom, also untick **HD** and turn off background blur and touch-up. |
| *"Wrong user name or password"* | Check the login in the camera's web page. A new Hikvision camera must be activated (given an admin password) before it streams. |
| *"No route to host"* / *"Camera did not answer"* | Your computer isn't on the camera's subnet, or the camera has no power. Check the cable lights and `ping` the camera. |
| The virtual camera isn't listed in the app | Start streaming first, then reopen the app's camera list. Some apps only look for cameras when they start. |
| CPU use too high | Choose **Hikvision (sub stream, lighter)**, or the sub stream of your camera. |

Logs are in `$XDG_RUNTIME_DIR/ipcam-webcam/log`.

## How it works

`ipcam-webcam` starts a small background loop that runs:

```
ffmpeg -rtsp_transport tcp -i <rtsp-url> -vf scale=1280:720,pad,fps=30,format=yuyv422 -f v4l2 /dev/videoN
```

It writes into the first v4l2loopback device it finds. If the module isn't loaded,
it loads it through `pkexec` with the label "IP Camera". If ffmpeg exits because the
camera disconnected, it starts again after 2 seconds. Before streaming, a quick
`ffprobe` test makes a wrong address or password fail within seconds.

The widget passes the address to the helper as a plain argument, never through a
shell, and shows it on screen with the password hidden.

## Security notes

- The panel saves your camera settings, **including the password in plain text**,
  in Omarchy's `~/.config/omarchy/shell.json`.
- While streaming, the RTSP address (with the password) appears in the
  process list (`ps`), as with any ffmpeg command.
- RTSP itself isn't encrypted. Keep cameras on a trusted network.

## Uninstall

```bash
ipcam-webcam stop
rm -rf ~/.config/omarchy/plugins/asus.ipcam ~/.local/bin/ipcam-webcam
omarchy-shell shell reloadPlugins
```

If an empty slot is left on the bar, remove the widget in the bar's settings.

## Tested with

- Hikvision DS-2CD2143G2-IU (firmware V5.7.23)
- Hikvision DS-2CD1043G2-LIU (firmware V5.8.40)
- Zoom Workplace 7.2 and Zoom in the browser, on Omarchy

## License

[MIT](LICENSE)
