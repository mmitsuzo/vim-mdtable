" test/test_auto.vim - Tests for auto-align.
scriptencoding utf-8

" A table that needs aligning.
let s:table = ['|a|b|', '|:-|-:|', '|1|2|']

function! SetUp() abort
  let g:mdtable_auto_align = 1
  setlocal filetype=markdown
endfunction

function! TearDown() abort
  unlet! g:mdtable_auto_align
endfunction

" Fill the buffer, start a new undo block, put the cursor on line lnum at the
" first match of pat, and run keys with :normal! (which fires InsertEnter and
" InsertLeave). Return the messages.
function! s:type(lines, lnum, pat, keys) abort
  silent %delete _
  call setline(1, a:lines)
  let &undolevels = &undolevels
  call cursor(a:lnum, match(getline(a:lnum), a:pat) + 1)
  return execute('normal! ' . a:keys)
endfunction

" Return lines with the text on line lnum (0-based) changed from pat to sub.
function! s:edit(lines, lnum, pat, sub) abort
  let lines = copy(a:lines)
  let lines[a:lnum] = substitute(lines[a:lnum], a:pat, a:sub, '')
  return lines
endfunction

" --- Enabling ---

function! Test_auto_align_on_insert_leave() abort
  call s:type(s:table, 3, '1', "ax\<Esc>")
  call assert_equal(mdtable#align_lines(s:edit(s:table, 2, '1', '1x')),
        \ getline(1, '$'))
endfunction

function! Test_auto_align_off_by_default() abort
  unlet g:mdtable_auto_align
  call s:type(s:table, 3, '1', "ax\<Esc>")
  call assert_equal(s:edit(s:table, 2, '1', '1x'), getline(1, '$'))
endfunction

function! Test_auto_align_can_be_turned_off() abort
  let g:mdtable_auto_align = 0
  call s:type(s:table, 3, '1', "ax\<Esc>")
  call assert_equal(s:edit(s:table, 2, '1', '1x'), getline(1, '$'))
endfunction

function! Test_auto_align_only_in_markdown() abort
  setlocal filetype=text
  call s:type(s:table, 3, '1', "ax\<Esc>")
  call assert_equal(s:edit(s:table, 2, '1', '1x'), getline(1, '$'))
endfunction

" --- Which tables ---

function! Test_auto_align_needs_delimiter_row() abort
  let lines = ['|a|b|', '|1|2|']
  call s:type(lines, 2, '1', "ax\<Esc>")
  call assert_equal(s:edit(lines, 1, '1', '1x'), getline(1, '$'))

  let lines = ['|a|', '|b|', '|-|']
  call s:type(lines, 2, 'b', "ax\<Esc>")
  call assert_equal(s:edit(lines, 1, 'b', 'bx'), getline(1, '$'))
endfunction

function! Test_auto_align_not_on_table_is_silent() abort
  let lines = ['text', ''] + s:table
  let out = s:type(lines, 1, 't', "ax\<Esc>")
  call assert_equal('', out)
  call assert_equal(s:edit(lines, 0, 't', 'tx'), getline(1, '$'))
endfunction

function! Test_auto_align_not_in_fenced_code_block() abort
  for fence in [
        \ ['```'],
        \ ['```vim'],
        \ ['~~~~', '~~~'],
        \ ['```', '~~~'],
        \ ['```', '``` x'],
        \ ['   ```'],
        \ ['> x', '```'],
        \ ]
    let lines = fence + s:table
    let lnum = len(fence) + 3
    call s:type(lines, lnum, '1', "ax\<Esc>")
    call assert_equal(s:edit(lines, lnum - 1, '1', '1x'), getline(1, '$'),
          \ string(fence))
  endfor
endfunction

function! Test_auto_align_after_fenced_code_block() abort
  for fence in [
        \ ['```', '```'],
        \ ['```', 'x', '````  '],
        \ ['~~~', '| a |', '~~~'],
        \ ['``` a`b'],
        \ ['    ```'],
        \ ['``'],
        \ ]
    let lines = fence + s:table
    let lnum = len(fence) + 3
    call s:type(lines, lnum, '1', "ax\<Esc>")
    call assert_equal(
          \ fence + mdtable#align_lines(s:edit(s:table, 2, '1', '1x')),
          \ getline(1, '$'), string(fence))
  endfor
endfunction

function! Test_in_fence() abort
  call setline(1, ['a', '```', 'b', '```', 'c', '~~~', 'd'])
  call assert_equal([0, 0, 1, 1, 0, 0, 1],
        \ map(range(1, 7), 'mdtable#in_fence(v:val)'))
endfunction

" --- Buffer handling ---

function! Test_auto_align_keeps_cursor() abort
  call s:type(s:table, 3, '2', "ax\<Esc>")
  call assert_equal(3, line('.'))
  call assert_equal(match(getline(3), '2\zsx') + 1, col('.'))
endfunction

function! Test_auto_align_one_undo_restores_before_insert() abort
  call s:type(s:table, 3, '1', "ax\<Esc>")
  call assert_notequal(s:edit(s:table, 2, '1', '1x'), getline(1, '$'))
  normal! u
  call assert_equal(s:table, getline(1, '$'))
endfunction

function! Test_auto_align_without_change_is_own_undo_step() abort
  call s:type(s:table, 3, '1', "i\<Esc>")
  call assert_equal(mdtable#align_lines(s:table), getline(1, '$'))
  normal! u
  call assert_equal(s:table, getline(1, '$'))
endfunction

function! Test_auto_align_unchanged_table_is_not_modified() abort
  let lines = mdtable#align_lines(s:table)
  call setline(1, lines)
  setlocal nomodified
  let tick = b:changedtick
  call cursor(3, 3)
  execute "normal! i\<Esc>"
  call assert_equal(tick, b:changedtick)
  call assert_false(&modified)
endfunction
