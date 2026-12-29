vim9script noclear

# Open Yazi in a popup terminal and edit the files selected with Enter.
if exists('g:loaded_simple_yazi')
  finish
endif

# Fall back to netrw when the external Yazi executable is unavailable.
if !executable('yazi')
  nnoremap <silent> <leader>e <Cmd>Explore<CR>
  finish
endif

g:loaded_simple_yazi = 1

import autoload 'popupterm.vim'

def Error(message: string)
  echohl ErrorMsg
  echomsg message
  echohl None
enddef

def InitialPath(argument: string): string
  # :Yazi's file argument is already expanded by Vim; argv() is literal.
  final path = empty(argument) ? expand('%:p') : argument
  if empty(path) || path =~# '^[[:alnum:].+-]\+://'
    return getcwd()
  endif
  return fnamemodify(path, ':p')
enddef

# Runs after the Yazi popup has closed.
def EditChosen(chooser: string, origin: number, replace: number)
  final files = filereadable(chooser) ? readfile(chooser) : []
  delete(chooser)
  if empty(files)
    return
  endif
  win_gotoid(origin)
  # fnameescape() keeps %, #, `, $, ", and spaces literal for :edit/:badd.
  execute 'edit' fnameescape(files[0])
  for file in files[1 :]
    execute 'badd' fnameescape(file)
  endfor
  # Drop the directory listing Yazi replaced, unless it is still shown.
  if replace > 0 && bufexists(replace) && win_findbuf(replace)->empty()
    execute 'silent! bwipeout' replace
  endif
enddef

# replace: buffer to wipe after files were opened (e.g. `vim DIRECTORY`).
def Open(argument: string, replace = 0)
  if !executable('yazi')
    Error('Yazi executable not found in PATH')
    return
  endif

  final chooser = tempname()
  final origin = win_getid()
  if !popupterm.Open(
      ['yazi', '--chooser-file', chooser, InitialPath(argument)],
      {on_exit: (_) => EditChosen(chooser, origin, replace)})
    Error('Could not start Yazi')
  endif
enddef

command! -nargs=? -complete=file Yazi Open(<q-args>)
nnoremap <silent> <leader>e <Cmd>Yazi<CR>

# Prefer Yazi for `vim DIRECTORY`; netrw remains the fallback underneath.
def OpenDirectoryArgument()
  # Skip Ex mode (vim -e/-E), where a popup terminal cannot be used.
  if mode(1) =~# '^c' || argc() != 1 || !isdirectory(argv(0))
    return
  endif
  final directory = fnamemodify(argv(0), ':p')
  final listing = getbufinfo({buflisted: 1})
    ->filter((_, info) => fnamemodify(info.name, ':p') ==# directory)
  Open(argv(0), empty(listing) ? 0 : listing[0].bufnr)
enddef

augroup YaziDirectoryStartup
  autocmd!
  autocmd VimEnter * OpenDirectoryArgument()
augroup END

defcompile
