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

def OnExit(popup: number, buffer: number, origin: number, chooser: string,
    replace: number)
  # The job has ended; the popup may still be open, and it is not allowed to
  # :edit from a popup window, so close it before touching any files.
  if index(popup_list(), popup) >= 0
    popup_close(popup)
  endif
  if bufexists(buffer)
    execute 'silent! bwipeout!' buffer
  endif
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
  final width = max([20, float2nr(&columns * 0.8)])
  final height = max([5, float2nr(&lines * 0.8)])
  var popup = 0
  var buffer = 0
  # A List command runs without a shell, so no path character needs quoting.
  buffer = term_start(
    ['yazi', '--chooser-file', chooser, InitialPath(argument)], {
      hidden: true,
      term_cols: width,
      term_rows: height,
      term_kill: 'term',
      exit_cb: (_, _) => OnExit(popup, buffer, origin, chooser, replace),
    })
  if buffer == 0
    Error('Could not start Yazi')
    return
  endif
  setbufvar(buffer, '&bufhidden', 'wipe')
  setbufvar(buffer, '&buflisted', false)
  popup = popup_create(buffer, {
    minwidth: width,
    minheight: height,
    border: [],
    borderchars: ['─', '│', '─', '│', '╭', '╮', '╯', '╰'],
    highlight: 'Normal',
  })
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
