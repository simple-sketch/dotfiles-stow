# mpv: uosc UI with thumbfast thumbnails

Minimal mpv config: the uosc UI, thumbfast seekbar thumbnails, and yt-dlp
playback for YouTube capped at 1080p without AV1, since this iGPU cannot decode
AV1 in hardware.

## Install

Needs the Void packages `mpv`, `uosc`, and `yt-dlp`. From the repository root:

```sh
sudo xbps-install mpv uosc yt-dlp
stow --target="$HOME" mpv
```

`mpv.conf` loads uosc and its fonts straight from `/usr/share/mpv`, so the
links from uosc's `README.voidlinux` are not needed.

## thumbfast

`scripts/thumbfast.lua` is a copy of [thumbfast](https://github.com/po5/thumbfast)
(MPL-2.0) from its `master` branch; Void does not package it. To update it:

```sh
curl -fL -o mpv/.config/mpv/scripts/thumbfast.lua \
  https://raw.githubusercontent.com/po5/thumbfast/master/thumbfast.lua
```
