# mpv: uosc UI with seekbar thumbnails

Minimal mpv config: the uosc UI, seekbar thumbnails, and yt-dlp
playback for YouTube capped at 1080p without AV1, since this iGPU cannot decode
AV1 in hardware.

## Install

Needs the Void packages `mpv`, `uosc`, `yt-dlp`, `curl`, and `ffmpeg`. From the repository root:

```sh
sudo xbps-install mpv uosc yt-dlp curl ffmpeg
stow --target="$HOME" mpv
```

`mpv.conf` loads uosc and its fonts straight from `/usr/share/mpv`, so the
links from uosc's `README.voidlinux` are not needed.

## Thumbnails

YouTube videos use YouTube's own storyboards: small frames every 1-10 seconds
depending on video length, so a thumbnail can be up to 5 seconds off. Local
files use [thumbfast](https://github.com/po5/thumbfast). Live streams, videos
without a storyboard, and other sites show no thumbnail.

`scripts/thumbfast/` is one mpv script, because uosc only talks to a script
with that name:

- `main.lua`: ours, loads thumbfast and picks the provider
- `storyboard.lua`: ours, downloads and draws YouTube storyboards
- `thumbfast.lua`: unmodified copy of upstream `master` (MPL-2.0), never edit it

To update thumbfast, overwrite that one file:

```sh
curl -fL -o mpv/.config/mpv/scripts/thumbfast/thumbfast.lua \
  https://raw.githubusercontent.com/po5/thumbfast/master/thumbfast.lua
```

Then hover the timeline of one local file and one YouTube video. If upstream
changed in an incompatible way, mpv usually logs a `[thumbfast]` error and turns
storyboards off; `git checkout` on that file restores the old version.
