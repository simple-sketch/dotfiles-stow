vim9script

# Run a command in a centred popup terminal; a minimal vim-floaterm stand-in.
#
# Options:
#   cwd:           working directory for the command.
#   width, height: fraction of the screen to fill (default 0.8).
#   keep_on_error: when the command fails, leave the popup open in
#                  Terminal-Normal mode so its output can be read; close it
#                  with :q. on_exit is not called in that case.
#   on_exit:       func(number) called with the exit status after the popup
#                  has closed, so it may edit files in the original window.
#
# Returns false when the terminal could not be started.
export def Open(command: list<string>, options: dict<any> = {}): bool
  # Leave room for the border so the popup always fits on the screen.
  final width = max([20, min([&columns - 2,
    float2nr(&columns * get(options, 'width', 0.8))])])
  final height = max([5, min([&lines - 3,
    float2nr(&lines * get(options, 'height', 0.8))])])
  var popup = 0
  var buffer = 0
  final job_options: dict<any> = {
    hidden: true,
    term_cols: width,
    term_rows: height,
    term_kill: 'term',
    exit_cb: (_, status) => Exited(popup, buffer, status, options),
  }
  if has_key(options, 'cwd')
    job_options.cwd = options.cwd
  endif
  # A List command runs without a shell, so no argument needs quoting.
  buffer = term_start(command, job_options)
  if buffer == 0
    return false
  endif
  setbufvar(buffer, '&bufhidden', 'wipe')
  setbufvar(buffer, '&buflisted', false)
  try
    popup = popup_create(buffer, {
      minwidth: width,
      maxwidth: width,
      minheight: height,
      maxheight: height,
      border: [],
      borderchars: ['─', '│', '─', '│', '╭', '╮', '╯', '╰'],
      highlight: 'Normal',
    })
  catch
    # E.g. E861: only one popup terminal can exist; do not leak the job.
    job_stop(term_getjob(buffer), 'kill')
    execute 'silent! bwipeout!' buffer
    return false
  endtry
  return true
enddef

def Exited(popup: number, buffer: number, status: number,
    options: dict<any>)
  if status != 0 && get(options, 'keep_on_error', false)
    return
  endif
  # :edit is not allowed from a popup window, so close it first.
  if index(popup_list(), popup) >= 0
    popup_close(popup)
  endif
  if bufexists(buffer)
    execute 'silent! bwipeout!' buffer
  endif
  if has_key(options, 'on_exit')
    call(options.on_exit, [status])
  endif
enddef
