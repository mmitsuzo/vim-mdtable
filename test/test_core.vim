" test/test_core.vim - Tests for parsing, aligning and compacting.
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

" Inputs used for the idempotence and round-trip properties.
let s:samples = [
      \ s:example,
      \ ['| a | b |', '| - | - |', '| 1 |', '| 1 | 2 | 3 |'],
      \ ['  | x | y |', '|---|---|', '    | long cell | z |'],
      \ ['| no | delim |', '| row | here |'],
      \ ['| `a|b` | c', '|:-:|', '| --- | x |'],
      \ ['|', '|---|', '| a |'],
      \ ]

" --- Examples ---

function! Test_example_align() abort
  call assert_equal(s:example_aligned, mdtable#align_lines(s:example))
endfunction

function! Test_example_compact() abort
  call assert_equal(s:example_compacted, mdtable#compact_lines(s:example))
endfunction

" --- Table range ---

function! Test_range_contiguous_lines() abort
  call setline(1, ['text', '| a |', '  | b |', '| c |', '', '| d |'])
  call assert_equal([2, 4], mdtable#range(2))
  call assert_equal([2, 4], mdtable#range(3))
  call assert_equal([2, 4], mdtable#range(4))
  call assert_equal([6, 6], mdtable#range(6))
endfunction

function! Test_range_not_on_table() abort
  call setline(1, ['text', '| a |', 'a | b |'])
  call assert_equal([0, 0], mdtable#range(1))
  call assert_equal([0, 0], mdtable#range(3))
endfunction

function! Test_indent_of_first_line() abort
  let input = ['  | a | b |', '|---|---|', "\t| c | d |"]
  call assert_equal(
        \ ['  | a   | b   |', '  | --- | --- |', '  | c   | d   |'],
        \ mdtable#align_lines(input))
  call assert_equal(
        \ ['  | a | b |', '  | --- | --- |', '  | c | d |'],
        \ mdtable#compact_lines(input))
endfunction

" --- Parsing ---

function! Test_parse_escaped_pipe() abort
  call assert_equal(['a \| b', 'c'], mdtable#parse_row('| a \| b | c |').cells)
endfunction

function! Test_parse_pipe_in_code_span() abort
  call assert_equal(['`a', 'b`'], mdtable#parse_row('| `a|b` |').cells)
  call assert_equal(['`a\|b`'], mdtable#parse_row('| `a\|b` |').cells)
endfunction

function! Test_parse_strip_ascii_blanks_only() abort
  let row = mdtable#parse_row("|  \t a  b \t | 　x　 |")
  call assert_equal(['a  b', '　x　'], row.cells)
endfunction

function! Test_parse_indent() abort
  call assert_equal("  \t", mdtable#parse_row("  \t| a |").indent)
endfunction

function! Test_parse_missing_trailing_pipe() abort
  call assert_equal(['a', 'b'], mdtable#parse_row('| a | b').cells)
  call assert_equal(['a', 'b'], mdtable#parse_row('| a | b |  ').cells)
  call assert_equal(['| a | b |'], mdtable#compact_lines(['| a | b']))
  call assert_equal(['| a   | b   |'], mdtable#align_lines(['| a | b']))
endfunction

function! Test_parse_empty_cells() abort
  call assert_equal(['', 'a', ''], mdtable#parse_row('|| a |  |').cells)
  call assert_equal([], mdtable#parse_row('|').cells)
endfunction

function! Test_delimiter_row_detection() abort
  for cells in [['---'], [':-', '-:', ':-:', '-'], [':---:']]
    call assert_true(mdtable#is_delimiter_row(cells), string(cells))
  endfor
  for cells in [[], ['--', 'x'], ['::'], [':'], ['- -'], ['', '---'], ['=']]
    call assert_false(mdtable#is_delimiter_row(cells), string(cells))
  endfor
  call assert_true(mdtable#parse(['| a |', '|:-:|']).has_delim)
  call assert_false(mdtable#parse(['| a | b |', '| --- | x |']).has_delim)
endfunction

function! Test_dashes_after_second_line_are_content() abort
  let input = ['| a |', '| b |', '| --- |', '| :-: |']
  call assert_false(mdtable#parse(input).has_delim)
  call assert_equal(['| a   |', '| b   |', '| --- |', '| :-: |'],
        \ mdtable#align_lines(input))
  call assert_equal(input, mdtable#compact_lines(input))

  let input = ['| a |', '|---|', '| ---- |']
  call assert_equal(['| a    |', '| ---- |', '| ---- |'],
        \ mdtable#align_lines(input))
  call assert_equal(['| a |', '| --- |', '| ---- |'],
        \ mdtable#compact_lines(input))
endfunction

" --- Rows with a different number of cells ---

function! Test_align_pads_short_body_rows() abort
  call assert_equal(
        \ ['| a   | b   | c   |', '| --- | --- | --- |', '| 1   |     |     |'],
        \ mdtable#align_lines(['| a | b | c |', '|---|---|---|', '| 1 |']))
endfunction

function! Test_align_keeps_long_rows() abort
  call assert_equal(
        \ ['| a   |', '| --- |', '| 1   | 2   | three |', '| x   |'],
        \ mdtable#align_lines(['| a |', '|---|', '| 1 | 2 | three |', '| x |']))
endfunction

function! Test_align_keeps_header_and_delimiter_cell_count() abort
  " The delimiter row is shorter than the header.
  call assert_equal(
        \ ['|   a | b   | c   |', '| --: |', '|   1 | 2   |     |'],
        \ mdtable#align_lines(['| a | b | c |', '|--:|', '| 1 | 2 |']))
  " The header is shorter than the delimiter row and the body.
  call assert_equal(
        \ ['| a   |', '| --- | :-: |', '| 1   |  2  |'],
        \ mdtable#align_lines(['| a |', '|---|:-:|', '| 1 | 2 |']))
endfunction

function! Test_align_without_delimiter_pads_rows_after_header() abort
  call assert_equal(
        \ ['| a   | b   |', '| 1   |     |'],
        \ mdtable#align_lines(['| a | b |', '| 1 |']))
endfunction

function! Test_compact_keeps_cell_count() abort
  let input = ['| a | b | c |', '|--:|', '| 1 |', '| 1 | 2 | 3 | 4 |']
  call assert_equal(
        \ ['| a | b | c |', '| --: |', '| 1 |', '| 1 | 2 | 3 | 4 |'],
        \ mdtable#compact_lines(input))
endfunction

" --- Align output ---

function! Test_align_display_width_and_minimum() abort
  call assert_equal(
        \ ['| あいう | x   |', '| ------ | --- |', '| a      | yy  |'],
        \ mdtable#align_lines(['| あいう | x |', '|---|---|', '| a | yy |']))
  call assert_equal(['|     |'], mdtable#align_lines(['| |']))
endfunction

function! Test_align_ignores_delimiter_dashes_for_width() abort
  call assert_equal(
        \ ['|  a  |', '| :-: |'],
        \ mdtable#align_lines(['| a |', '|:----------:|']))
endfunction

function! Test_align_delimiter_keeps_colons() abort
  call assert_equal(
        \ ['| aaaaa | bbbbb | ccccc | ddddd |',
        \  '| :---- | :---: | ----: | ----- |'],
        \ mdtable#align_lines(['| aaaaa | bbbbb | ccccc | ddddd |',
        \                       '|:-|:-:|-:|-|']))
endfunction

function! Test_align_cell_alignment() abort
  call assert_equal(
        \ ['| h     |   h   |     h | h     |',
        \  '| :---- | :---: | ----: | ----- |',
        \  '| x     |   x   |     x | x     |',
        \  '| 12345 | 12345 | 12345 | 12345 |'],
        \ mdtable#align_lines(['| h | h | h | h |', '|:-|:-:|-:|-|',
        \                       '| x | x | x | x |',
        \                       '| 12345 | 12345 | 12345 | 12345 |']))
endfunction

function! Test_align_center_extra_space_on_right() abort
  call assert_equal(
        \ ['| abcd |', '| :--: |', '|  x   |', '|  xy  |', '| abc  |'],
        \ mdtable#align_lines(['| abcd |', '|:-:|', '|x|', '|xy|', '|abc|']))
endfunction

function! Test_align_without_delimiter_is_left() abort
  call assert_equal(
        \ ['| a   | b     |', '| ccc | ddddd |'],
        \ mdtable#align_lines(['|a|b|', '|ccc|ddddd|']))
endfunction

" --- Compact output ---

function! Test_compact_spacing() abort
  call assert_equal(['| a | b |  | c |'],
        \ mdtable#compact_lines(["|a|   b  |\t|  c  |"]))
endfunction

function! Test_compact_delimiter_cells() abort
  call assert_equal(['| a | b | c | d |', '| --- | :-- | :-: | --: |'],
        \ mdtable#compact_lines(['|a|b|c|d|', '|-----|:----|:---:|----:|']))
endfunction

" --- Properties ---

function! Test_align_is_idempotent() abort
  for input in s:samples
    let once = mdtable#align_lines(input)
    call assert_equal(once, mdtable#align_lines(once), string(input))
  endfor
endfunction

function! Test_compact_is_idempotent() abort
  for input in s:samples
    let once = mdtable#compact_lines(input)
    call assert_equal(once, mdtable#compact_lines(once), string(input))
  endfor
endfunction

function! Test_compact_then_align_equals_align() abort
  for input in s:samples
    call assert_equal(mdtable#align_lines(input),
          \ mdtable#align_lines(mdtable#compact_lines(input)), string(input))
  endfor
endfunction
