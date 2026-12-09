# mpv: uosc UI with thumbfast thumbnails

mpv config tuned for an Intel HD 630 laptop on Sway and PipeWire: VA-API
decoding, Vulkan `gpu-next`, smooth motion on 60 Hz, and the uosc UI with
thumbfast seekbar thumbnails. There is no yt-dlp and no MPRIS plugin.

## Install

Needs the Void packages `mpv` and `uosc`. From the repository root:

```sh
sudo xbps-install mpv uosc
stow --target="$HOME" mpv
```

`mpv.conf` loads uosc and its fonts straight from `/usr/share/mpv`, so the
links from uosc's `README.voidlinux` are not needed.

## thumbfast

`scripts/thumbfast.lua` is a copy of [thumbfast](https://github.com/po5/thumbfast)
(MPL-2.0) at commit `3b02f84d6f1fd2fd94110357e06b989883420a8c`; Void does not
package it. To update it:

```sh
curl -fL -o mpv/.config/mpv/scripts/thumbfast.lua \
  https://raw.githubusercontent.com/po5/thumbfast/master/thumbfast.lua
```

Then record the new commit here.
