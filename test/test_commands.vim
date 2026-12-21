" test/test_commands.vim - Tests for commands, mappings and buffer handling.
scriptencoding utf-8

let s:example = [
      \ '| 名前 | 値 | 備考 |',
      \ '|:--|:-:|--:|',
      \ '| りんご | 1 |  |',
      \ '| b | 100000 | a \| b |',
      \ '| c |',
      \ ]

let s:example_aligned = [
      \ '| 名前   |   値   |   備考 |',
      \ '| :----- | :----: | -----: |',
      \ '| りんご |   1    |        |',
      \ '| b      | 100000 | a \| b |',
      \ '| c      |        |        |',
      \ ]

let s:example_compacted = [
      \ '| 名前 | 値 | 備考 |',
      \ '| :-- | :-: | --: |',
      \ '| りんご | 1 |  |',
      \ '| b | 100000 | a \| b |',
      \ '| c |',
      \ ]

" Compacting the aligned example keeps the cells that aligning added.
let s:example_aligned_compacted = s:example_compacted[:-2] + ['| c |  |  |']

" Fill the buffer, start a new undo block and put the cursor on line lnum at
" the byte index of the first match of pat (0 if pat is empty).
function! s:setup(lines, lnum, pat) abort
  call setline(1, a:lines)
  let &undolevels = &undolevels
  call cursor(a:lnum, empty(a:pat) ? 1 : match(getline(a:lnum), a:pat) + 1)
endfunction

" Return the byte index of the first match of pat in line lnum.
function! s:col_of(lnum, pat) abort
  return match(getline(a:lnum), a:pat) + 1
endfunction

" --- Commands and mappings ---

function! Test_command_align() abort
  call s:setup(['text'] + s:example + ['text'], 2, '')
  MdTableAlign
  call assert_equal(['text'] + s:example_aligned + ['text'], getline(1, '$'))
endfunction

function! Test_command_compact() abort
  call s:setup(s:example, 5, '')
  MdTableCompact
  call assert_equal(s:example_compacted, getline(1, '$'))
endfunction

function! Test_plug_mappings() abort
  call s:setup(s:example, 1, '')
  execute "normal \<Plug>(mdtable-align)"
  call assert_equal(s:example_aligned, getline(1, '$'))
  execute "normal \<Plug>(mdtable-compact)"
  call assert_equal(s:example_aligned_compacted, getline(1, '$'))
endfunction

function! Test_no_default_mappings() abort
  let lines = split(execute('map') . execute('map!'), "\n")
  call filter(lines, 'v:val =~? "mdtable"')
  call assert_notequal([], lines)
  for line in lines
    call assert_match('^...<Plug>(mdtable-', line)
  endfor
endfunction

" --- Table range ---

function! Test_not_on_table_warns() abort
  call s:setup(['text', '| a |'], 1, '')
  setlocal nomodified
  let tick = b:changedtick
  let out = execute('MdTableAlign')
  call assert_match('mdtable: No table under the cursor', out)
  call assert_equal(['text', '| a |'], getline(1, '$'))
  call assert_equal(tick, b:changedtick)
endfunction

" --- Buffer handling ---

function! Test_unchanged_result_does_not_modify() abort
  call s:setup(s:example_aligned, 1, '')
  setlocal nomodified
  let tick = b:changedtick
  MdTableAlign
  call assert_equal(tick, b:changedtick)
  call assert_false(&modified)

  call s:setup(s:example_compacted, 1, '')
  setlocal nomodified
  let tick = b:changedtick
  MdTableCompact
  call assert_equal(tick, b:changedtick)
  call assert_false(&modified)
endfunction

function! Test_single_undo() abort
  for cmd in ['MdTableAlign', 'MdTableCompact']
    call s:setup(s:example_aligned[0:1] + s:example[2:], 3, '')
    let before = getline(1, '$')
    let nr = changenr()
    execute cmd
    call assert_notequal(before, getline(1, '$'), cmd)
    normal! u
    call assert_equal(before, getline(1, '$'), cmd)
    call assert_equal(nr, changenr(), cmd)
  endfor
endfunction

function! Test_nomodifiable_shows_one_line_error() abort
  call s:setup(s:example, 1, '')
  setlocal nomodifiable
  let out = ''
  try
    let out = execute('MdTableAlign')
  catch
    call assert_report('Unexpected exception: ' . v:exception)
  endtry
  setlocal modifiable
  call assert_equal(s:example, getline(1, '$'))
  call assert_equal(1, len(split(out, "\n")), out)
  call assert_match("mdtable: .*'modifiable'", out)
endfunction

function! Test_registers_search_and_options_are_kept() abort
  call s:setup(s:example, 3, '')
  setlocal modified
  call setreg('"', 'unnamed')
  call setreg('a', 'reg a')
  let @/ = 'pattern'
  let hist = histget(':', -1)
  let opts = execute('set all') . execute('setlocal all')
  execute "normal \<Plug>(mdtable-align)"
  MdTableCompact
  call assert_equal(s:example_aligned_compacted, getline(1, '$'))
  call assert_equal('unnamed', getreg('"'))
  call assert_equal('reg a', getreg('a'))
  call assert_equal('pattern', @/)
  call assert_equal(hist, histget(':', -1))
  call assert_equal(opts, execute('set all') . execute('setlocal all'))
endfunction

" --- Cursor preservation ---

function! Test_cursor_same_character_after_align() abort
  call s:setup(s:example_compacted, 1, '値')
  MdTableAlign
  call assert_equal([1, s:col_of(1, '値')], [line('.'), col('.')])

  call s:setup(s:example_compacted, 3, '1')
  MdTableAlign
  call assert_equal([3, s:col_of(3, '1')], [line('.'), col('.')])

  call s:setup(s:example_compacted, 4, '100\zs000')
  MdTableAlign
  call assert_equal([4, s:col_of(4, '100\zs000')], [line('.'), col('.')])
endfunction

function! Test_cursor_same_character_after_compact() abort
  call s:setup(s:example_aligned, 3, 'ご')
  MdTableCompact
  call assert_equal([3, s:col_of(3, 'ご')], [line('.'), col('.')])

  call s:setup(s:example_aligned, 2, ':-*\zs:')
  MdTableCompact
  call assert_equal([2, s:col_of(2, ':-\zs:')], [line('.'), col('.')])
endfunction

function! Test_cursor_with_escaped_pipe() abort
  call s:setup(['|  a \| b   |  x |'], 1, 'b')
  MdTableCompact
  call assert_equal('| a \| b | x |', getline(1))
  call assert_equal(s:col_of(1, 'b'), col('.'))
endfunction

function! Test_cursor_on_delimiter() abort
  call s:setup(['|a|bb|'], 1, 'a\zs|')
  MdTableAlign
  call assert_equal('| a   | bb  |', getline(1))
  call assert_equal(7, col('.'))
endfunction

function! Test_cursor_in_padding_goes_to_nearest_character() abort
  call s:setup(['| abc   | x   |'], 1, 'c\zs ')
  MdTableCompact
  call assert_equal(s:col_of(1, 'c'), col('.'))

  call s:setup(['|   abc | x   |', '| --: | --- |'], 1, ' \zs ')
  MdTableCompact
  call assert_equal(s:col_of(1, 'a'), col('.'))
endfunction

function! Test_cursor_in_empty_cell() abort
  " The cursor is on the blank between the second and third '|'.
  call s:setup(['| a | | b |'], 1, 'a |\zs ')
  MdTableAlign
  call assert_equal('| a   |     | b   |', getline(1))
  call assert_equal(8, col('.'))
endfunction

function! Test_cursor_in_indent_goes_to_first_delimiter() abort
  call s:setup(['    |a|'], 1, '')
  MdTableAlign
  call assert_equal('    | a   |', getline(1))
  call assert_equal(5, col('.'))
endfunction
