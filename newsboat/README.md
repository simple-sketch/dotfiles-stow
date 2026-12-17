# Newsboat

Minimal newsboat setup in XDG paths (`~/.config/newsboat`) with Vim keys.
Links open through `newsboat-open`: YouTube and video links play in mpv,
everything else goes to `xdg-open`.

| Key | Action |
| --- | --- |
| `o`, `l` | open (videos in mpv) |
| `v` | play in mpv and mark read |
| `a` | play audio only and mark read |

## Install

```sh
mkdir -p "$HOME/.local/share/newsboat"
stow --target="$HOME" newsboat
```

Newsboat keeps its cache in `~/.local/share/newsboat`, outside this repository.
