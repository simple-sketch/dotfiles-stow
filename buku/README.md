# Buku

Bookmarks in [buku](https://github.com/jarun/buku), browsed with `fzbuku`, an
fzf front end that lists categories first and then their bookmarks. The
bookmark database is part of this package, so a fresh install has the same
bookmarks.

| Path | Contents |
| --- | --- |
| `.local/bin/fzbuku` | fzf browser: categories, then bookmarks |
| `.local/share/applications/fzbuku.desktop` | launcher entry, opens fzbuku in Foot |
| `.local/share/icons/hicolor/scalable/apps/fzbuku.svg` | launcher icon |
| `.local/share/buku/bookmarks.db` | the buku database (SQLite, committed as binary) |

## Usage

```sh
fzbuku          # pick a category, then bookmarks
fzbuku QUERY    # search all bookmarks for QUERY
```

| Key | Action |
| --- | --- |
| `Enter` | open selection(s) in Firefox, including YouTube; other video sites and files in mpv |
| `Ctrl-v` | open selection(s) in mpv |
| `Tab` | mark several |
| `Ctrl-y` | copy URL(s) |
| `Ctrl-e` | edit in `$EDITOR` |
| `Ctrl-d` | delete (asks first) |
| `Ctrl-p` | preview: bookmark details or the web page (w3m) |
| `Ctrl-/` | hide or show the preview |
| `→` | choose the category |
| `←` | back to categories, if nothing is marked |
| `Esc` | back to categories, or quit |

While the search box has text, `←` and `→` move the text cursor instead.
The search matches titles, tags, and URLs. YouTube channels open on their
Videos tab.

Categories are tags of the form `cat:NAME`; a bookmark with several is listed in
each:

```sh
buku -u ID --tag + cat:dev    # set a category
buku -u ID --tag - cat:dev    # remove it
```

In Sway, **Super+M** opens fzbuku in a floating Foot window, or focuses
it when it is already open (the `sway` package binds it).

Set `FZBUKU_BROWSER` to use a browser other than Firefox.

## Install

Needs the Void packages `buku`, `fzf`, `jq`, `wl-clipboard`, `foot`, `mpv`,
`yt-dlp`, and `firefox`; `w3m` is optional (web page preview):

```sh
sudo xbps-install buku fzf jq wl-clipboard foot mpv yt-dlp firefox w3m
mkdir -p ~/.local/share/buku   # link the database file, not the directory
stow --target="$HOME" buku
```

## The database

`~/.local/share/buku/bookmarks.db` is a link into this repository, so every
change made with buku or fzbuku shows up in `git status`; commit it like any
other file. SQLite follows the link, so its temporary `-journal` file appears
next to the database here for a moment; `.gitignore` ignores it.

Check and back up the database before committing a large change:

```sh
sqlite3 ~/.local/share/buku/bookmarks.db 'PRAGMA integrity_check;'
cp ~/.local/share/buku/bookmarks.db ~/bookmarks.db.bak
```

Git cannot merge a binary database. Change bookmarks on one machine at a time
and pull before editing.
