" test/run.vim - Run all tests in test/test_*.vim.
"
" Usage: vim -N -u NONE -i NONE -es -S test/run.vim
"        nvim -u NONE -i NONE -es -S test/run.vim
"
" Prints the results to stdout and exits with a non-zero status if any test
" fails.

set nocompatible
set encoding=utf-8
scriptencoding utf-8

let s:root = fnamemodify(expand('<sfile>:p'), ':h:h')
let &runtimepath = s:root . ',' . &runtimepath
runtime plugin/mdtable.vim

let s:output = []
let s:failed = 0
let s:total = 0

function! s:run_file(file) abort
  execute 'source' fnameescape(a:file)
  let names = []
  for line in split(execute('function /^Test_'), "\n")
    let name = matchstr(line, '^function \zsTest_\w\+\ze(')
    if !empty(name)
      call add(names, name)
    endif
  endfor
  for name in sort(names)
    let s:total += 1
    let v:errors = []
    try
      enew!
      if exists('*SetUp')
        call SetUp()
      endif
      call call(name, [])
    catch
      call add(v:errors, 'Exception: ' . v:exception . ' @ ' . v:throwpoint)
    finally
      if exists('*TearDown')
        call TearDown()
      endif
    endtry
    if empty(v:errors)
      call add(s:output, 'PASS ' . name)
    else
      let s:failed += 1
      call add(s:output, 'FAIL ' . name)
      for err in v:errors
        call add(s:output, '    ' . err)
      endfor
    endif
    execute 'delfunction' name
  endfor
  for name in ['SetUp', 'TearDown']
    if exists('*' . name)
      execute 'delfunction' name
    endif
  endfor
endfunction

try
  for s:file in sort(glob(s:root . '/test/test_*.vim', 1, 1))
    call s:run_file(s:file)
  endfor
catch
  let s:failed += 1
  call add(s:output, 'ERROR ' . v:exception . ' @ ' . v:throwpoint)
endtry

call add(s:output, printf('%s: %d tests, %d passed, %d failed',
      \ has('nvim') ? 'Neovim' : 'Vim', s:total, s:total - s:failed, s:failed))

enew!
call setline(1, s:output)
%print
if s:failed
  cquit!
endif
qall!
