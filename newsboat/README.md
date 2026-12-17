# Newsboat

Minimal newsboat setup in XDG paths (`~/.config/newsboat`) with Vim keys.
Links open through `newsboat-open`: YouTube and video links play in mpv,
everything else goes to `xdg-open`.

| Key | Action |
| --- | --- |
| `o` (`l` in an article) | open the link (videos in mpv) |
| `v` | play in mpv and mark read |
| `a` | play audio only (small floating window) and mark read |
| `l` / `h` | enter / leave a feed or article |

## Install

Needs the Void packages `newsboat`, `mpv`, `yt-dlp`, and `libnotify` (for the
"Loading…" notification), plus the [mpv package](../mpv/README.md):

```sh
sudo xbps-install newsboat mpv yt-dlp libnotify
stow --target="$HOME" mpv newsboat
```

Newsboat creates its cache in `~/.local/share/newsboat`, outside this
repository. The `sway` package floats the audio-only player (`mpv-audio`).
