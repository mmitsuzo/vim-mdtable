" autoload/mdtable.vim - Align, compact and create Markdown tables.

let s:save_cpo = &cpo
set cpo&vim

" A '|' that is not immediately preceded by '\'.
let s:DELIM_PAT = '\\\@<!|'
" A delimiter row cell, after trimming.
let s:DELIM_CELL_PAT = '^:\?-\+:\?$'
" A table line.
let s:TABLE_LINE_PAT = '^\s*|'
" Minimum column width when aligning.
let s:MIN_WIDTH = 3

" Strip ASCII spaces and tabs from both ends of a string.
function! s:trim(s) abort
  return substitute(a:s, '^[ \t]*\(.\{-}\)[ \t]*$', '\1', '')
endfunction

" Parse one table line.
" Returns {'indent': string, 'cells': [string, ...]}; cells are trimmed.
function! mdtable#parse_row(line) abort
  let parts = split(a:line, s:DELIM_PAT, 1)
  let indent = matchstr(parts[0], '^\s*')
  let cells = parts[1:]
  " The text after the last '|' is a cell only if the trailing '|' is
  " missing, that is, if it contains something other than blanks.
  if !empty(cells) && cells[-1] =~# '^[ \t]*$'
    call remove(cells, -1)
  endif
  return {'indent': indent, 'cells': map(cells, 's:trim(v:val)')}
endfunction

" Return 1 if the cells form a delimiter row.
function! mdtable#is_delimiter_row(cells) abort
  if empty(a:cells)
    return 0
  endif
  for cell in a:cells
    if cell !~# s:DELIM_CELL_PAT
      return 0
    endif
  endfor
  return 1
endfunction

" Return the alignment of a delimiter cell: 'l', 'c', 'r' or '' (none).
function! s:cell_align(cell) abort
  let left = a:cell[0] ==# ':'
  let right = a:cell[-1:] ==# ':'
  return left && right ? 'c' : left ? 'l' : right ? 'r' : ''
endfunction

" Parse a list of table lines.
" Returns a dict:
"   indent:    indentation of the first line
"   rows:      list of cell lists, one per line
"   has_delim: 1 if the second line is a delimiter row
"   aligns:    alignment of each delimiter cell ('l', 'c', 'r' or '')
function! mdtable#parse(lines) abort
  let parsed = map(copy(a:lines), 'mdtable#parse_row(v:val)')
  let rows = map(copy(parsed), 'v:val.cells')
  let has_delim = len(rows) >= 2 && mdtable#is_delimiter_row(rows[1])
  return {
        \ 'indent': empty(parsed) ? '' : parsed[0].indent,
        \ 'rows': rows,
        \ 'has_delim': has_delim,
        \ 'aligns': has_delim ? map(copy(rows[1]), 's:cell_align(v:val)') : [],
        \ }
endfunction

" Build a line from cells, with one space on each side of every '|'.
function! s:join(indent, cells) abort
  if empty(a:cells)
    return a:indent . '|'
  endif
  return a:indent . '| ' . join(a:cells, ' | ') . ' |'
endfunction

" Pad a cell to the given display width.
function! s:pad(text, width, align) abort
  let n = a:width - strdisplaywidth(a:text)
  if n <= 0
    return a:text
  endif
  if a:align ==# 'r'
    return repeat(' ', n) . a:text
  elseif a:align ==# 'c'
    let left = n / 2
    return repeat(' ', left) . a:text . repeat(' ', n - left)
  endif
  return a:text . repeat(' ', n)
endfunction

" Build a delimiter cell of the given width.
function! s:delim_cell(align, width) abort
  if a:align ==# 'c'
    return ':' . repeat('-', a:width - 2) . ':'
  elseif a:align ==# 'l'
    return ':' . repeat('-', a:width - 1)
  elseif a:align ==# 'r'
    return repeat('-', a:width - 1) . ':'
  endif
  return repeat('-', a:width)
endfunction

" Return the aligned version of the table lines.
function! mdtable#align_lines(lines) abort
  let t = mdtable#parse(a:lines)
  if empty(t.rows)
    return []
  endif
  let header_len = len(t.rows[0])

  " Pad body rows that are shorter than the header.
  let rows = []
  for i in range(len(t.rows))
    let cells = copy(t.rows[i])
    let is_body = i > (t.has_delim ? 1 : 0)
    if is_body && len(cells) < header_len
      call extend(cells, repeat([''], header_len - len(cells)))
    endif
    call add(rows, cells)
  endfor

  " Column widths, ignoring the delimiter row.
  let widths = []
  for i in range(len(rows))
    if t.has_delim && i == 1
      continue
    endif
    for j in range(len(rows[i]))
      let w = strdisplaywidth(rows[i][j])
      if j >= len(widths)
        call add(widths, s:MIN_WIDTH)
      endif
      if w > widths[j]
        let widths[j] = w
      endif
    endfor
  endfor
  " Columns that only the delimiter row has.
  while len(widths) < max(map(copy(rows), 'len(v:val)'))
    call add(widths, s:MIN_WIDTH)
  endwhile

  let result = []
  for i in range(len(rows))
    let cells = []
    for j in range(len(rows[i]))
      let align = j < len(t.aligns) ? t.aligns[j] : ''
      if t.has_delim && i == 1
        call add(cells, s:delim_cell(align, widths[j]))
      else
        call add(cells, s:pad(rows[i][j], widths[j], align))
      endif
    endfor
    call add(result, s:join(t.indent, cells))
  endfor
  return result
endfunction

" Return the compacted version of the table lines.
function! mdtable#compact_lines(lines) abort
  let t = mdtable#parse(a:lines)
  let result = []
  for i in range(len(t.rows))
    let cells = t.rows[i]
    if t.has_delim && i == 1
      let cells = map(copy(t.aligns),
            \ '{"l": ":--", "c": ":-:", "r": "--:", "": "---"}[v:val]')
    endif
    call add(result, s:join(t.indent, cells))
  endfor
  return result
endfunction

" Return [first, last] line numbers of the table around line lnum of the
" current buffer, or [0, 0] if lnum is not on a table.
function! mdtable#range(lnum) abort
  if getline(a:lnum) !~# s:TABLE_LINE_PAT
    return [0, 0]
  endif
  let first = a:lnum
  while first > 1 && getline(first - 1) =~# s:TABLE_LINE_PAT
    let first -= 1
  endwhile
  let last = a:lnum
  let n = line('$')
  while last < n && getline(last + 1) =~# s:TABLE_LINE_PAT
    let last += 1
  endwhile
  return [first, last]
endfunction

" Return the 0-based byte indices of the delimiter '|'s in a line.
function! s:delim_positions(line) abort
  let positions = []
  let i = match(a:line, s:DELIM_PAT)
  while i >= 0
    call add(positions, i)
    let i = match(a:line, s:DELIM_PAT, i + 1)
  endwhile
  return positions
endfunction

" Describe where byte index col of a table line is, in a way that survives
" reformatting:
"   {'delim': k}            on the k-th delimiter
"   {'cell': k, 'char': n}  on the n-th character of the k-th cell's text
" A position in the indentation counts as the first delimiter. A position in
" the blanks around a cell's text counts as the nearest character of it.
function! s:cursor_location(line, col) abort
  let d = s:delim_positions(a:line)
  if empty(d) || a:col <= d[0]
    return {'delim': 0}
  endif
  let k = len(filter(copy(d), 'v:val <= a:col')) - 1
  if d[k] == a:col
    return {'delim': k}
  endif
  let start = d[k] + 1
  let raw = strpart(a:line, start, (k + 1 < len(d) ? d[k + 1] : len(a:line)) - start)
  let text = s:trim(raw)
  let offset = a:col - start - len(matchstr(raw, '^[ \t]*'))
  if offset <= 0 || empty(text)
    let char = 0
  elseif offset >= len(text)
    let char = strchars(text, 1) - 1
  else
    let char = strchars(strpart(text, 0, offset), 1)
  endif
  return {'cell': k, 'char': char}
endfunction

" Return the byte index in line of a location from s:cursor_location().
function! s:location_col(line, loc) abort
  let d = s:delim_positions(a:line)
  if empty(d)
    return 0
  endif
  if has_key(a:loc, 'delim')
    return d[min([a:loc.delim, len(d) - 1])]
  endif
  let k = a:loc.cell
  " Blanks after the trailing '|' are not a cell.
  if k + 1 >= len(d)
    return d[-1]
  endif
  let start = d[k] + 1
  let raw = strpart(a:line, start, d[k + 1] - start)
  let text = s:trim(raw)
  if empty(text)
    return start
  endif
  let char = min([a:loc.char, strchars(text, 1) - 1])
  return start + len(matchstr(raw, '^[ \t]*')) + byteidx(text, char)
endfunction

function! s:warn(msg) abort
  echohl WarningMsg
  echomsg 'mdtable: ' . a:msg
  echohl None
endfunction

function! s:error(msg) abort
  echohl ErrorMsg
  echomsg 'mdtable: ' . a:msg
  echohl None
endfunction

" Format the table under the cursor with Func, a function that takes and
" returns a list of lines.
function! s:format(Func) abort
  if !&modifiable
    call s:error("Cannot change the buffer: 'modifiable' is off")
    return
  endif
  let [first, last] = mdtable#range(line('.'))
  if first == 0
    call s:warn('No table under the cursor')
    return
  endif
  let lines = getline(first, last)
  call s:replace(first, lines, a:Func(lines), 0)
endfunction

" Replace the lines starting at line first with new, which may have a
" different number of lines. Nothing is written if new equals lines. If join
" is set, the change joins the previous undo block.
" Without the optional [lnum, col] argument, the cursor stays on the same
" character of the same cell, which needs new to have as many lines as lines.
" With it, the cursor is put there.
function! s:replace(first, lines, new, join, ...) abort
  if a:new ==# a:lines
    return
  endif
  let lnum = line('.')
  let loc = a:0 ? {} : s:cursor_location(getline(lnum), col('.') - 1)
  if a:join
    " Fails after an undo; the change then gets its own undo block.
    silent! undojoin
  endif
  let n = len(a:lines)
  call setline(a:first, a:new[: n - 1])
  if len(a:new) > n
    call append(a:first + n - 1, a:new[n :])
  elseif len(a:new) < n
    call deletebufline(bufnr('%'), a:first + len(a:new), a:first + n - 1)
  endif
  if a:0
    call cursor(a:1[0], a:1[1])
  else
    call cursor(lnum, s:location_col(a:new[lnum - a:first], loc) + 1)
  endif
endfunction

" Align the table under the cursor.
function! mdtable#align() abort
  call s:format(function('mdtable#align_lines'))
endfunction

" Compact the table under the cursor.
function! mdtable#compact() abort
  call s:format(function('mdtable#compact_lines'))
endfunction

" --- Converting from CSV and TSV ---

" A line that is skipped when converting.
let s:BLANK_PAT = '^[ \t]*$'

" Split one CSV line into fields, following RFC 4180 with separator sep: a
" field that starts with '"' is quoted, and '""' inside it is one '"'. Text
" after the closing quote is kept as it is. A '"' inside an unquoted field is
" an ordinary character. Throws 'mdtable: ...' if a quoted field is not
" closed on the line.
function! mdtable#parse_csv_line(line, sep) abort
  let fields = []
  let field = ''
  " 'start' of a field, 'plain' (unquoted), 'quoted', or 'quote' (a '"' was
  " just seen inside a quoted field).
  let state = 'start'
  for c in split(a:line, '\zs')
    if state ==# 'quoted'
      if c ==# '"'
        let state = 'quote'
      else
        let field .= c
      endif
    elseif c ==# a:sep
      call add(fields, field)
      let field = ''
      let state = 'start'
    elseif state ==# 'start' && c ==# '"'
      let state = 'quoted'
    elseif state ==# 'quote' && c ==# '"'
      let field .= c
      let state = 'quoted'
    else
      let field .= c
      let state = 'plain'
    endif
  endfor
  if state ==# 'quoted'
    throw 'mdtable: Quoted fields that span lines are not supported'
  endif
  call add(fields, field)
  return fields
endfunction

" Split one TSV line into fields. Quotes have no special meaning.
function! mdtable#parse_tsv_line(line) abort
  return split(a:line, "\t", 1)
endfunction

" Return an aligned table built from rows, a list of field lists. The first
" row is the header. Every row gets as many cells as the longest one, '|' in
" a field becomes '\|', and a delimiter row of '---' is added.
function! mdtable#from_rows(rows) abort
  if empty(a:rows)
    return []
  endif
  let ncols = max(map(copy(a:rows), 'len(v:val)'))
  let lines = []
  for fields in a:rows
    let cells = map(copy(fields), 'substitute(v:val, "|", "\\\\|", "g")')
    call extend(cells, repeat([''], ncols - len(cells)))
    call add(lines, s:join('', cells))
  endfor
  call insert(lines, s:join('', repeat(['---'], ncols)), 1)
  return mdtable#align_lines(lines)
endfunction

" Return the table converted from CSV lines with separator sep. Blank lines
" are skipped and a '\r' at the end of a line is removed.
function! mdtable#csv_to_lines(lines, sep) abort
  return mdtable#from_rows(map(s:data_lines(a:lines),
        \ 'mdtable#parse_csv_line(v:val, a:sep)'))
endfunction

" Return the table converted from TSV lines, like mdtable#csv_to_lines().
function! mdtable#tsv_to_lines(lines) abort
  return mdtable#from_rows(map(s:data_lines(a:lines),
        \ 'mdtable#parse_tsv_line(v:val)'))
endfunction

function! s:data_lines(lines) abort
  let lines = map(copy(a:lines), 'substitute(v:val, "\r$", "", "")')
  return filter(lines, 'v:val !~# s:BLANK_PAT')
endfunction

" Return [first, last] line numbers of the block of non-blank lines around
" line lnum, or [0, 0] if lnum is blank.
function! s:paragraph(lnum) abort
  if getline(a:lnum) =~# s:BLANK_PAT
    return [0, 0]
  endif
  let first = a:lnum
  while first > 1 && getline(first - 1) !~# s:BLANK_PAT
    let first -= 1
  endwhile
  let last = a:lnum
  let n = line('$')
  while last < n && getline(last + 1) !~# s:BLANK_PAT
    let last += 1
  endwhile
  return [first, last]
endfunction

" Convert lines line1 to line2 with Func, which takes and returns a list of
" lines. If range is 0, the block of non-blank lines around the cursor is
" converted instead.
function! s:convert(line1, line2, range, Func) abort
  if !&modifiable
    call s:error("Cannot change the buffer: 'modifiable' is off")
    return
  endif
  let [first, last] = a:range ? [a:line1, a:line2] : s:paragraph(line('.'))
  let lines = first == 0 ? [] : getline(first, last)
  try
    let new = a:Func(lines)
  catch /^mdtable: /
    call s:error(v:exception[9:])
    return
  endtry
  if empty(new)
    call s:warn('No data to convert')
    return
  endif
  call s:replace(first, lines, new, 0, [first, 1])
endfunction

" :MdTableFromCSV. sep is the separator; empty means ','.
function! mdtable#from_csv(line1, line2, range, sep) abort
  let sep = empty(a:sep) ? ',' : a:sep
  if strchars(sep) != 1 || sep =~# '["\r\n]'
    call s:error('The separator must be one character other than ''"''')
    return
  endif
  call s:convert(a:line1, a:line2, a:range,
        \ {lines -> mdtable#csv_to_lines(lines, sep)})
endfunction

" :MdTableFromTSV.
function! mdtable#from_tsv(line1, line2, range) abort
  call s:convert(a:line1, a:line2, a:range, function('mdtable#tsv_to_lines'))
endfunction

" Return 1 if line lnum is inside a fenced code block (CommonMark rules:
" an opening fence is at least three '`' or '~' indented by at most three
" spaces; it is closed by a fence of the same character that is at least as
" long and has nothing but blanks after it; an unclosed fence runs to the end
" of the buffer).
function! mdtable#in_fence(lnum) abort
  let fence = ''
  for line in getline(1, a:lnum - 1)
    if empty(fence)
      let fence = matchstr(line, '^ \{0,3}\zs\(`\{3,}\|\~\{3,}\)')
      " The info string of a backtick fence cannot contain a backtick.
      if fence[0] ==# '`' && stridx(line, '`', matchend(line, '^ *`\+')) >= 0
        let fence = ''
      endif
    else
      let char = fence[0] ==# '~' ? '\~' : '`'
      if line =~# '^ \{0,3}' . char . '\{' . len(fence) . ',}[ \t]*$'
        let fence = ''
      endif
    endif
  endfor
  return !empty(fence)
endfunction

" [bufnr, b:changedtick] when Insert mode was entered.
let s:insert_start = [-1, -1]

" Called on InsertEnter when auto-align is enabled.
function! mdtable#insert_enter() abort
  let s:insert_start = [bufnr('%'), b:changedtick]
endfunction

" Called on InsertLeave when auto-align is enabled. Align the table under the
" cursor if its second line is a delimiter row and it is not inside a fenced
" code block. Otherwise do nothing, silently. If Insert mode changed the
" buffer, the alignment joins that change's undo block.
function! mdtable#insert_leave() abort
  let changed = s:insert_start[0] == bufnr('%')
        \ && s:insert_start[1] != b:changedtick
  let s:insert_start = [-1, -1]
  if !&modifiable
    return
  endif
  let [first, last] = mdtable#range(line('.'))
  if first == 0
    return
  endif
  let lines = getline(first, last)
  if !mdtable#parse(lines).has_delim || mdtable#in_fence(first)
    return
  endif
  call s:replace(first, lines, mdtable#align_lines(lines), changed)
endfunction

let &cpo = s:save_cpo
unlet s:save_cpo
