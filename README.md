# dotfiles

My personal dotfiles for Void Linux and a Sway/Noctalia desktop, managed with GNU Stow.

## Install

**On a new machine, run
[void-setup-elogind](https://github.com/simple-sketch/void-setup-elogind)
instead.** It installs the packages, clones this repository, and links all of it.

To link packages by hand, you need Git and GNU Stow. Each top-level directory is a
Stow package; name the ones you want, or use `stow */` for all of them:

```sh
git clone https://github.com/simple-sketch/dotfiles-stow.git "$HOME/dotfiles-stow"
cd "$HOME/dotfiles-stow"
# Stow stops at files that already exist, such as Void's default ones.
mkdir -p ~/.dotfiles-backup
mv ~/.bashrc ~/.bash_profile ~/.dotfiles-backup/
stow bash foot kitty noctalia pipewire shikane sway wallpapers
```

`.stowrc` sets the target to your home directory and links single files, never
whole directories, so programs do not write their own files into this repository.
A file added to a package later needs `stow PACKAGE` again.

An older checkout may still have whole directories linked. Before relinking it
with `stow -R */`, move ignored files such as `vim/.vim/plugged` and
`vim/.vim/undo` out of the repository (`git status --ignored` lists them), because
Stow would link each of them.

Git reads your name and email from a file outside this repository, and refuses to
commit without it:

```sh
git config --file ~/.config/git/identity user.name "NAME"
git config --file ~/.config/git/identity user.email "EMAIL"
```

## What the packages need

| Package | Void packages and setup |
| --- | --- |
| `bash` | `bash-completion`, `eza`, `bat`, `fzf`, `fd`, `ripgrep`, `jq`, `zoxide`; `sysupdate` uses `xtools` and `flatpak`, `vsva` uses `vsv` |
| `buku` | see its [README](buku/README.md) |
| `foot`, `zed` | JetBrainsMono Nerd Font; see the [Zed README](zed/README.md) |
| `git` | `delta` (without it, `git log` shows nothing), `github-cli` |
| `lazygit` | `lazygit`, `delta` |
| `lazyvim` | `neovim`, `neovide`, `tree-sitter-cli`, `ripgrep`, `fd`, a C compiler (`base-devel`) |
| `mpv`, `newsboat` | see their READMEs: [mpv](mpv/README.md), [newsboat](newsboat/README.md) |
| `sway` | `noctalia`, `foot`, `kitty`, `firefox`, `luciole`, `shikane`, `python3`, `jq`, `gnome-keyring`, `libnotify`, `pipewire`, `wireplumber`, [`sway-overview`](https://github.com/simple-sketch/sway-overview) (Super+O; without it, Noctalia's window switcher opens); also the `buku` (Super+M) and `lazyvim` (Super+T) packages |
| `swayimg` | `swayimg` |
| `vim` | `vim`, `curl` (downloads the plugins at first start) |
| `xdg-desktop-portal` | `luciole`, `gnome-keyring`, `xdg-desktop-portal-gtk`, `xdg-desktop-portal-wlr` with `wmenu`, `slurp`, and `grim` for screen sharing and screenshots |
| `yazi` | `yazi`; run `ya pkg install` once, or Enter and `l` do nothing |

## Audio

Sway starts `runsvdir` on `~/.config/sway/audio-services`, which runs PipeWire,
WirePlumber, and pipewire-pulse for the session. To restart one:
`sv restart ~/.config/sway/audio-services/wireplumber`. The `pipewire` package is
recommended: it stops PipeWire from loading its X11 bell module, which starts
Xwayland at login.

Sway starts at login on tty1. If it fails within ten seconds, you stay logged in
and can read `~/.local/state/sway.log`.

## Checks

`make check` lints the shell scripts, validates the Sway and Noctalia configs, and
runs the monitor-profile tests. It needs `shellcheck`, `shfmt`, `sway`, `noctalia`,
and `python3`. To run it before each commit, enable the hook once per clone
(`git commit --no-verify` skips it):

```sh
git config core.hooksPath .githooks
```

`make check-links` checks that every package is linked, and `./check-setup.sh`
that the linked setup works.
