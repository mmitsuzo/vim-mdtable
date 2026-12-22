" test/test_convert.vim - Tests for converting from CSV and TSV.
scriptencoding utf-8

let s:csv = [
      \ 'Name,Price,Note',
      \ 'apple,100,"red, sweet"',
      \ '"say ""hi""",5,a|b',
      \ 'banana,,',
      \ ]

let s:csv_table = [
      \ '| Name     | Price | Note       |',
      \ '| -------- | ----- | ---------- |',
      \ '| apple    | 100   | red, sweet |',
      \ '| say "hi" | 5     | a\|b       |',
      \ '| banana   |       |            |',
      \ ]

" Fill the buffer, start a new undo block and put the cursor on line lnum.
function! s:setup(lines, lnum) abort
  silent %delete _
  call setline(1, a:lines)
  let &undolevels = &undolevels
  call cursor(a:lnum, 1)
endfunction

" --- Parsing ---

function! Test_parse_csv_line() abort
  call assert_equal(['a', 'b', 'c'], mdtable#parse_csv_line('a,b,c', ','))
  call assert_equal([''], mdtable#parse_csv_line('', ','))
  call assert_equal(['', '', ''], mdtable#parse_csv_line(',,', ','))
  call assert_equal(['a,b', 'c'], mdtable#parse_csv_line('"a,b",c', ','))
  call assert_equal(['say "hi"'], mdtable#parse_csv_line('"say ""hi"""', ','))
  call assert_equal([''], mdtable#parse_csv_line('""', ','))
  " A '"' inside an unquoted field is an ordinary character.
  call assert_equal(['a"b', 'c'], mdtable#parse_csv_line('a"b,c', ','))
  " Text after the closing quote is kept.
  call assert_equal(['ab c', 'd'], mdtable#parse_csv_line('"ab" c,d', ','))
  " Blanks are part of a field; a quote after a blank does not start quoting.
  call assert_equal([' a ', ' "b"'], mdtable#parse_csv_line(' a , "b"', ','))
  call assert_equal(['a', 'b;c'], mdtable#parse_csv_line('a;"b;c"', ';'))
  call assert_equal(['名前', '値'], mdtable#parse_csv_line('名前、値', '、'))
endfunction

function! Test_parse_csv_line_unclosed_quote_throws() abort
  " Not assert_fails(): an error message makes Vim -es exit non-zero.
  let caught = ''
  try
    call mdtable#parse_csv_line('a,"b', ',')
  catch
    let caught = v:exception
  endtry
  call assert_equal('mdtable: Quoted fields that span lines are not supported',
        \ caught)
endfunction

function! Test_parse_tsv_line() abort
  call assert_equal(['a', 'b c', ''], mdtable#parse_tsv_line("a\tb c\t"))
  call assert_equal(['"a', 'b"'], mdtable#parse_tsv_line("\"a\tb\""))
endfunction

" --- Converting lines ---

function! Test_csv_example() abort
  call assert_equal(s:csv_table, mdtable#csv_to_lines(s:csv, ','))
endfunction

function! Test_tsv_example() abort
  let tsv = ["名前\t値", "りんご\t1", "b\t100000"]
  call assert_equal([
        \ '| 名前   | 値     |',
        \ '| ------ | ------ |',
        \ '| りんご | 1      |',
        \ '| b      | 100000 |',
        \ ], mdtable#tsv_to_lines(tsv))
endfunction

function! Test_ragged_rows_are_padded_to_longest() abort
  call assert_equal([
        \ '| a   |     |     |',
        \ '| --- | --- | --- |',
        \ '| 1   | 2   | 3   |',
        \ '| x   |     |     |',
        \ ], mdtable#csv_to_lines(['a', '1,2,3', 'x'], ','))
endfunction

function! Test_blank_lines_and_cr_are_skipped() abort
  call assert_equal(['| a   | b   |', '| --- | --- |', '| 1   | 2   |'],
        \ mdtable#csv_to_lines(["a,b\r", '', " \t", "1,2\r"], ','))
  call assert_equal([], mdtable#csv_to_lines(['', '  '], ','))
endfunction

function! Test_fields_are_trimmed() abort
  call assert_equal(['| a   | b   |', '| --- | --- |'],
        \ mdtable#csv_to_lines(['  a ,"  b  "'], ','))
endfunction

function! Test_converted_table_parses_back_to_fields() abort
  let t = mdtable#parse(mdtable#csv_to_lines(['a|b,c\|d,\'], ','))
  call assert_true(t.has_delim)
  call assert_equal(['a\|b', 'c\\|d', '\'], t.rows[0])
endfunction

function! Test_converted_table_is_aligned_and_round_trips() abort
  for table in [s:csv_table, mdtable#csv_to_lines(['a|b,c\|d,\'], ',')]
    call assert_equal(table, mdtable#align_lines(table))
    call assert_equal(table, mdtable#align_lines(mdtable#compact_lines(table)))
  endfor
endfunction

" --- Commands and mappings ---

function! Test_command_converts_paragraph_under_cursor() abort
  call s:setup(['text', ''] + s:csv + ['', 'text'], 4)
  MdTableFromCSV
  call assert_equal(['text', ''] + s:csv_table + ['', 'text'], getline(1, '$'))
  call assert_equal([3, 1], [line('.'), col('.')])
endfunction

function! Test_command_with_range() abort
  call s:setup(['keep,me'] + s:csv + ['keep,me'], 1)
  2,5MdTableFromCSV
  call assert_equal(['keep,me'] + s:csv_table + ['keep,me'], getline(1, '$'))
  call assert_equal([2, 1], [line('.'), col('.')])
endfunction

function! Test_command_range_with_blank_lines_shrinks() abort
  call s:setup(['a,b', '', '1,2', 'end'], 1)
  1,3MdTableFromCSV
  call assert_equal(['| a   | b   |', '| --- | --- |', '| 1   | 2   |', 'end'],
        \ getline(1, '$'))
endfunction

function! Test_command_separator_argument() abort
  call s:setup(['a;b', '1;"2;3"'], 1)
  MdTableFromCSV ;
  call assert_equal(['| a   | b   |', '| --- | --- |', '| 1   | 2;3 |'],
        \ getline(1, '$'))
endfunction

function! Test_command_pipe_separator() abort
  " '\|' gives '|' as the separator.
  call s:setup(['a|b', '1|2'], 1)
  MdTableFromCSV \|
  call assert_equal(['| a   | b   |', '| --- | --- |', '| 1   | 2   |'],
        \ getline(1, '$'))
  " A bare '|' ends the command, so the default ',' is used.
  call s:setup(['a|b', '1|2'], 1)
  execute 'MdTableFromCSV |'
  call assert_equal(['| a\|b |', '| ---- |', '| 1\|2 |'], getline(1, '$'))
endfunction

function! Test_command_bad_separator() abort
  " '"' starts a comment after a -bar command, so it is tested directly.
  for cmd in ['MdTableFromCSV ab', 'call mdtable#from_csv(1, 1, 1, ''"'')']
    call s:setup(['a,b'], 1)
    let out = execute(cmd)
    call assert_match('mdtable: The separator must be one character', out, cmd)
    call assert_equal(['a,b'], getline(1, '$'))
  endfor
endfunction

function! Test_command_tsv() abort
  call s:setup(["a\tb", "1\t2"], 2)
  MdTableFromTSV
  call assert_equal(['| a   | b   |', '| --- | --- |', '| 1   | 2   |'],
        \ getline(1, '$'))
endfunction

function! Test_unclosed_quote_shows_error_and_keeps_buffer() abort
  call s:setup(['a,"b', 'c",d'], 1)
  let tick = b:changedtick
  let out = execute('MdTableFromCSV')
  call assert_equal(1, len(split(out, "\n")), out)
  call assert_match('mdtable: Quoted fields that span lines are not supported', out)
  call assert_equal(['a,"b', 'c",d'], getline(1, '$'))
  call assert_equal(tick, b:changedtick)
endfunction

function! Test_blank_line_warns() abort
  call s:setup(['a,b', '', '1,2'], 2)
  let tick = b:changedtick
  let out = execute('MdTableFromCSV')
  call assert_match('mdtable: No data to convert', out)
  call assert_equal(tick, b:changedtick)
endfunction

function! Test_convert_single_undo() abort
  for cmd in ['MdTableFromCSV', '1,3MdTableFromCSV']
    call s:setup(['a,b', '', '1,2'], 1)
    let nr = changenr()
    execute cmd
    call assert_notequal(['a,b', '', '1,2'], getline(1, '$'), cmd)
    normal! u
    call assert_equal(['a,b', '', '1,2'], getline(1, '$'), cmd)
    call assert_equal(nr, changenr(), cmd)
  endfor
endfunction

function! Test_convert_nomodifiable() abort
  call s:setup(s:csv, 1)
  setlocal nomodifiable
  let out = execute('MdTableFromCSV')
  setlocal modifiable
  call assert_equal(s:csv, getline(1, '$'))
  call assert_equal(1, len(split(out, "\n")), out)
  call assert_match("mdtable: .*'modifiable'", out)
endfunction

function! Test_convert_keeps_registers_search_and_options() abort
  call s:setup(['a,b', '', '1,2', '', "p\tq"], 1)
  call setreg('"', 'unnamed')
  call setreg('a', 'reg a')
  let @/ = 'pattern'
  let opts = execute('set all') . execute('setlocal all')
  1,3MdTableFromCSV
  execute "normal G\<Plug>(mdtable-from-tsv)"
  call assert_equal(['| a   | b   |', '| --- | --- |', '| 1   | 2   |', '',
        \ '| p   | q   |', '| --- | --- |'], getline(1, '$'))
  call assert_equal('unnamed', getreg('"'))
  call assert_equal('reg a', getreg('a'))
  call assert_equal('pattern', @/)
  call assert_equal(opts, execute('set all') . execute('setlocal all'))
endfunction

function! Test_plug_mappings_normal() abort
  call s:setup(s:csv + ['', "x\ty"], 2)
  execute "normal \<Plug>(mdtable-from-csv)"
  call assert_equal(s:csv_table + ['', "x\ty"], getline(1, '$'))
  call cursor(line('$'), 1)
  execute "normal \<Plug>(mdtable-from-tsv)"
  call assert_equal(s:csv_table + ['', '| x   | y   |', '| --- | --- |'],
        \ getline(1, '$'))
endfunction

function! Test_plug_mappings_visual() abort
  call s:setup(['a,b', '1,2', 'x,y'], 1)
  let hist = histget(':', -1)
  execute "normal Vj\<Plug>(mdtable-from-csv)"
  call assert_equal(['| a   | b   |', '| --- | --- |', '| 1   | 2   |', 'x,y'],
        \ getline(1, '$'))
  call assert_equal(hist, histget(':', -1))

  call s:setup(['keep', "a\tb", 'keep'], 2)
  execute "normal V\<Plug>(mdtable-from-tsv)"
  call assert_equal(['keep', '| a   | b   |', '| --- | --- |', 'keep'],
        \ getline(1, '$'))
endfunction
