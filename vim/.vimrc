vim9script

# Tested with Vim 9.2; uses recent Vim9 features and bundled packages.
# Keep netrw available for :edit DIRECTORY, remote files, and Yazi fallback.

set nomodeline
set confirm

# Vim enables Kitty's CSI-u key protocol in Kitty, Foot, and Ghostty. It makes
# a physical Escape fail to match any <Esc> mapping (verified on 9.2.1031),
# including <Esc><Esc> below and lexima's Insert-mode <Esc>, so use legacy keys.
# Foot gets xterm's modifyOtherKeys level 2 instead: Escape stays a plain byte,
# but Alt-j arrives as its own key, never confused with Escape followed by j.
if &term =~# 'kitty\|foot\|ghostty'
  set keyprotocol=kitty:none,foot:mok2,ghostty:none
  &term = &term
endif

# Popup terminals for Lazygit here and Yazi in plugin/custom-yazi.vim.
import autoload 'popupterm.vim'

g:mapleader = ' '
g:maplocalleader = ' '

# Briefly show the region copied by a yank or inserted by a put.
g:hlyank_duration = 200
g:hlput_enable = true
g:hlput_duration = 200

# Useful packages bundled with Vim 9.
packadd! cfilter      # :Cfilter / :Lfilter to narrow quickfix and location lists
packadd! comment
packadd! editorconfig
packadd! helptoc      # :HelpToc outline for help, man and markdown buffers
packadd! hlyank
packadd! matchit

# Bootstrap the minimalist vim-plug manager once.
final vim_dir = expand('~/.vim')
final plug_path = vim_dir .. '/autoload/plug.vim'
const plug_url = 'https://raw.githubusercontent.com/junegunn/vim-plug/master/plug.vim'

def Error(message: string)
  echohl ErrorMsg
  echomsg message
  echohl None
enddef

if !filereadable(plug_path) && executable('curl')
  mkdir(fnamemodify(plug_path, ':h'), 'p', 0o700)
  # Download beside the destination so installation is an atomic rename.
  final plug_tmp = plug_path .. '.' .. getpid() .. '.tmp'
  try
    system('curl --connect-timeout 5 --max-time 30 -fsSLo '
      .. shellescape(plug_tmp) .. ' ' .. shellescape(plug_url))
    if v:shell_error == 0 && rename(plug_tmp, plug_path) != 0
      Error('Could not install vim-plug at ' .. plug_path)
    endif
  finally
    delete(plug_tmp)
  endtry
endif

if filereadable(plug_path)
  plug#begin(vim_dir .. '/plugged')

  Plug 'catppuccin/vim', { 'as': 'catppuccin' }
  Plug 'cohama/lexima.vim'
  # <CR> always starts a new line, even while the completion menu is shown.
  g:lexima_accept_pum_with_enter = 0
  Plug 'tpope/vim-repeat'
  Plug 'tpope/vim-surround'
  Plug 'wellle/targets.vim'
  # Requires the system fzf package's Vim runtime as well as its executable.
  Plug 'junegunn/fzf.vim'
  Plug 'airblade/vim-gitgutter'
  Plug 'mbbill/undotree', { 'on': 'UndotreeToggle' }

  plug#end()

  def InstallMissingPlugins()
    for plugin in values(g:plugs)
      if !isdirectory(get(plugin, 'dir', ''))
        execute 'PlugInstall --sync'
        silent! colorscheme catppuccin_frappe
        return
      endif
    endfor
  enddef

  augroup PlugBootstrap
    autocmd!
    autocmd VimEnter * InstallMissingPlugins()
  augroup END
else
  Error('vim-plug is unavailable; check curl/network access and restart Vim')
endif

# Use bat's normal preview; clear the custom preview command when reloading.
$FZF_PREVIEW_COMMAND = ''

# vim-plug configures filetypes itself; load the remaining Vim defaults after
# it so that filetype detection is not needlessly rebuilt during startup.
source $VIMRUNTIME/defaults.vim

# Editing defaults. Project .editorconfig files override indentation as needed.
set autoindent
set expandtab
set shiftwidth=4
set softtabstop=-1
set tabstop=4
set hidden
set autoread      # Silently reload unmodified buffers changed on disk.
set history=1000
set linebreak
set breakindent
# Send each redraw to the terminal atomically (DEC 2026, supported by Foot);
# avoids tearing and stale regions during scrolling.
set termsync
# Align similar lines and use a better diff algorithm in diff mode.
set diffopt+=linematch:60,algorithm:histogram

# Search and command-line completion.
set ignorecase
set smartcase
set hlsearch

if executable('rg')
  set grepprg=rg\ --vimgrep\ --smart-case
  set grepformat=%f:%l:%c:%m
endif

# Command-line autocompletion: show the popup menu while typing :, / and ?.
# Nothing is selected until <Tab>, so <CR> runs exactly what was typed.
set wildmode=noselect:lastused,full
set wildoptions=pum,fuzzy
augroup CmdlineAutocomplete
  autocmd!
  autocmd CmdlineChanged [:\/\?] wildtrigger()
augroup END
# Keep <Up>/<Down> for command-line history while the menu is shown.
cnoremap <expr> <Up>   wildmenumode() ? "\<C-E>\<Up>"   : "\<Up>"
cnoremap <expr> <Down> wildmenumode() ? "\<C-E>\<Down>" : "\<Down>"

# Insert-mode autocompletion from this buffer, other windows, listed and
# unloaded buffers (5 matches each). <Tab>/<S-Tab> pick, <C-y> accepts,
# <C-e> dismisses; <CR> keeps the text as shown and starts a new line.
set autocomplete
set complete=.^5,w^5,b^5,u^5
set completeopt=menuone,noselect,fuzzy,popup
set pumheight=10
set pumborder=round
inoremap <expr> <Tab>   pumvisible() ? "\<C-n>" : "\<Tab>"
inoremap <expr> <S-Tab> pumvisible() ? "\<C-p>" : "\<S-Tab>"

# Show the current search match and total while matches are highlighted.
def g:SearchMatchCount(): string
  if !v:hlsearch || empty(@/)
    return ''
  endif
  # Count beyond Vim's default limit, but keep status-line redraws responsive.
  final result = searchcount({maxcount: 0, timeout: 20})
  if empty(result)
    return ''
  endif
  if result.incomplete != 0
    return '[?/?] '
  endif
  return printf('[%d/%d] ', result.current, result.total)
enddef

# Interface.
# Distinguish Normal, Insert, and Replace modes by cursor shape.
&t_EI = "\e[2 q" # Steady block in Normal mode.
&t_SI = "\e[6 q" # Steady bar in Insert mode.
&t_SR = "\e[4 q" # Steady underline in Replace mode.

set number
set relativenumber
set signcolumn=yes
# Mark only the current line number, not a stripe across the code.
set cursorline
set cursorlineopt=number
set sidescrolloff=5
set laststatus=2
set statusline=%<%f\ %h%m%r%=%{g:SearchMatchCount()}%y\ %l:%c\ %P
set splitbelow
set splitright
set updatetime=250
set shortmess+=I # Skip the intro screen.
# Window title: file name, modified flag, and its directory.
set title
set titlestring=%t%(\ %M%)%(\ (%{expand('%:~:h')})%)\ -\ Vim

# Yanks go to the system clipboard; deletes and changes leave it alone. Plain p
# puts the last yank or delete, <leader>p puts the system clipboard.
if has('unnamedplus')
  nnoremap <expr> y v:register ==# '"' ? '"+y' : 'y'
  xnoremap <expr> y v:register ==# '"' ? '"+y' : 'y'
  nnoremap <expr> Y v:register ==# '"' ? '"+Y' : 'Y'
  xnoremap <expr> Y v:register ==# '"' ? '"+Y' : 'Y'
  nnoremap <leader>p "+p
  xnoremap <leader>p "+p
  nnoremap <leader>P "+P
endif

if has('termguicolors')
  set termguicolors
endif

# Catppuccin does not style GitGutter signs; use its diff colors.
augroup GitGutterColors
  autocmd!
  autocmd ColorScheme * highlight! link GitGutterAdd Added
  autocmd ColorScheme * highlight! link GitGutterChange Changed
  autocmd ColorScheme * highlight! link GitGutterDelete Removed
augroup END

# Same flavour as Neovim. It also sets g:terminal_ansi_colors, which Yazi and
# Lazygit follow in their popups; Yazi itself deliberately has no theme.
set background=dark
silent! colorscheme catppuccin_frappe

# Keep recovery files out of project directories.
final swap_dir = vim_dir .. '/swp'
final undo_dir = vim_dir .. '/undo'
for directory in [swap_dir, undo_dir]
  if !isdirectory(directory)
    mkdir(directory, 'p', 0o700)
  endif
endfor
&directory = swap_dir .. '//'
&undodir = undo_dir .. '//'
set undofile

# sudoedit works on copies in /var/tmp; keep their contents out of undo files.
augroup NoUndoForSudoedit
  autocmd!
  autocmd BufNewFile,BufReadPre /var/tmp/* setlocal noundofile
augroup END

# ModeChanged also handles leaving Insert mode with Ctrl-C.
def UpdateRelativeNumbers()
  if &l:buftype ==# '' && &l:number
    &l:relativenumber = mode() !~# '^[iR]'
  endif
enddef

augroup NumberToggle
  autocmd!
  autocmd ModeChanged *:[iR]*,[iR]*:* UpdateRelativeNumbers()
  autocmd WinEnter,BufWinEnter * UpdateRelativeNumbers()
augroup END

# Search for literal selected text without touching yank/delete registers,
# then open :substitute. A rectangular selection is not contiguous text.
def RenameVisualSelection()
  execute "normal! \<Esc>"
  if visualmode() ==# "\<C-v>"
    Error('Blockwise rename is unsupported; select characters or whole lines')
    return
  endif
  final selected_lines = getregion(getpos("'<"), getpos("'>"), {
    type: visualmode(),
    exclusive: &selection ==# 'exclusive',
  })
  if empty(selected_lines) || selected_lines == ['']
    Error('Cannot rename an empty selection')
    return
  endif
  final escaped_lines = mapnew(selected_lines, (_, line) => escape(line, '\'))
  @/ = '\V' .. join(escaped_lines, '\n')
  # Prepend non-remappable keys before any replacement text already typed.
  feedkeys(":%s///gc\<Left>\<Left>\<Left>", 'in')
enddef

# Reload files changed by checkouts, stashes, etc. (Vim only asks about buffers
# with unsaved changes, as 'autoread' is on) and refresh their GitGutter signs.
def RefreshAfterLazygit()
  checktime
  if exists(':GitGutterAll') == 2
    execute 'GitGutterAll'
  endif
enddef

# Open Lazygit for the current buffer's repository in a popup terminal.
# Lazygit finds the repository root from the buffer's directory itself.
def OpenLazygit()
  if !executable('lazygit')
    Error('lazygit is not installed or not on $PATH')
    return
  endif
  final directory = expand('%:p:h')
  # A failing Lazygit keeps its popup open (close with :q) to show the error.
  if !popupterm.Open(['lazygit'], {
      cwd: &buftype ==# '' && isdirectory(directory) ? directory : getcwd(),
      keep_on_error: true,
      width: 0.95,
      on_exit: (_) => RefreshAfterLazygit(),
    })
    Error('Could not start lazygit')
  endif
enddef

# Rename matches in this buffer with :substitute's built-in confirmation UI.
# Type the replacement, press Enter, then use y/n/a/q for each occurrence.
nnoremap <leader>r *N:%s///gc<Left><Left><Left>
xnoremap <leader>r <ScriptCmd>RenameVisualSelection()<CR>
nnoremap <leader>gg <ScriptCmd>OpenLazygit()<CR>
# Clean up the screen: clear search highlights, refresh diffs, and repaint
# (what Neovim and vim-sensible put on <C-l>, which moves windows here).
nnoremap <silent> <Esc><Esc> <Cmd>nohlsearch<Bar>diffupdate<Bar>redraw!<CR>
nnoremap <silent> <F5> <Cmd>UndotreeToggle<CR>
nnoremap <silent> <leader>ff <Cmd>Files<CR>
nnoremap <silent> <leader>fg <Cmd>RG<CR>
nnoremap <silent> <leader>fl <Cmd>BLines<CR>
nnoremap <silent> <leader>fb <Cmd>Buffers<CR>
nnoremap <silent> <leader>fo <Cmd>History<CR>
nnoremap <silent> <leader>fL <Cmd>Lines<CR>
nnoremap <silent> <leader>fs <Cmd>GFiles?<CR>
nnoremap <silent> <leader>fj <Cmd>Jumps<CR>
nnoremap <silent> <leader>fc <Cmd>Changes<CR>
nnoremap <silent> <leader>fC <Cmd>Commands<CR>

# Alt-j/Alt-k move the current line or visual selection, keeping the selection.
# A count moves that many lines, stopping at the start or end of the buffer.
nnoremap <M-j> <Cmd>execute 'move' min([line('.') + v:count1, line('$')])<CR>==
nnoremap <M-k> <Cmd>execute 'move' max([line('.') - v:count1 - 1, 0])<CR>==
xnoremap <M-j> :<C-u>execute "'<,'>move" min([line("'>") + v:count1, line('$')])<CR>gv=gv
xnoremap <M-k> :<C-u>execute "'<,'>move" max([line("'<") - v:count1 - 1, 0])<CR>gv=gv
# Outside Foot (Kitty, Ghostty, tmux, ...) Alt arrives as an Escape prefix, so
# map that too; there, Esc then j/k within 'timeoutlen' moves lines.
# Only Foot is trusted with the mapping below: it answers Vim's modifyOtherKeys
# query (t_RK), so Vim can tell Alt-d from a typed "ä". Elsewhere they can look
# the same and "ä" would trigger the Alt-d mapping.
if &term !~# 'foot' || &t_TI !~# '>4;2m'
  nmap <Esc>j <M-j>
  nmap <Esc>k <M-k>
  xmap <Esc>j <M-j>
  xmap <Esc>k <M-k>
else
  # With modifyOtherKeys, Vim turns other Alt keys into accented characters
  # (Alt-b becomes "â") in Insert mode and for terminal jobs such as shells,
  # fzf, Lazygit and Yazi. Send them as Escape + key, as terminals usually do.
  for key in split('abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ'
      .. '0123456789.,;:/?-_=+*#''"()[]{}>~!@$%^&`', '\zs')
      + ['lt', 'Bar', 'Bslash', 'Space', 'BS', 'CR', 'Tab']
    final rhs = '<Esc>' .. (len(key) > 1 ? $'<{key}>' : key)
    # imap, not inoremap, so lexima's Insert-mode <Esc> mapping still runs.
    execute $'imap <M-{key}> {rhs}'
    execute $'tnoremap <M-{key}> {rhs}'
  endfor
endif

# Vim otherwise sends Ctrl-Alt-X to terminal jobs as U+0098, which fzf ignores.
tnoremap <silent> <C-M-x> <Esc><C-x>

# Keep comment text objects on ic/ac; use ih/ah for GitGutter hunks.
omap ih <Plug>(GitGutterTextObjectInnerPending)
omap ah <Plug>(GitGutterTextObjectOuterPending)
xmap ih <Plug>(GitGutterTextObjectInnerVisual)
xmap ah <Plug>(GitGutterTextObjectOuterVisual)

# Move between splits without the extra Ctrl-W chord.
nnoremap <C-h> <C-w><C-h>
nnoremap <C-j> <C-w><C-j>
nnoremap <C-k> <C-w><C-k>
nnoremap <C-l> <C-w><C-l>

defcompile
