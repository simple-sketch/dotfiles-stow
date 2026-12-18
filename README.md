# dotfiles

My personal dotfiles for Void Linux and a Sway/Noctalia desktop, managed with GNU Stow.

## Install

Requires Git and GNU Stow.

```sh
git clone https://github.com/simple-sketch/dotfiles-stow.git "$HOME/dotfiles-stow"
cd "$HOME/dotfiles-stow"
stow --target="$HOME" bash foot kitty noctalia pipewire shikane sway
```

Each top-level directory is a Stow package. Replace the package names with the configurations you want, or use `stow --target="$HOME" */` to install everything. The `sway` package needs `pipewire` (its audio script starts WirePlumber and pipewire-pulse through those drop-ins), `noctalia`, `kitty`, and `shikane`.

The [Zed package](zed/README.md) adds a minimal Vim setup with a Space leader,
programming shortcuts, and a few Helix-inspired selection bindings:

```sh
stow --target="$HOME" zed
```

The [mpv package](mpv/README.md) sets up mpv with the uosc UI and thumbfast
seekbar thumbnails; it needs the Void packages `mpv`, `uosc`, and `yt-dlp`.

The [buku package](buku/README.md) adds `fzbuku`, an fzf bookmark browser, its
launcher entry, and the buku bookmark database itself; it needs the Void
packages `buku`, `fzf`, `jq`, and optionally `w3m`. Create
`~/.local/share/buku` before stowing so only the database file is linked.
