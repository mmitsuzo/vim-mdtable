" plugin/mdtable.vim - Align, compact and create Markdown tables.

if exists('g:loaded_mdtable')
  finish
endif
let g:loaded_mdtable = 1

let s:save_cpo = &cpo
set cpo&vim

command! -bar MdTableAlign call mdtable#align()
command! -bar MdTableCompact call mdtable#compact()
command! -bar -range -nargs=? MdTableFromCSV
      \ call mdtable#from_csv(<line1>, <line2>, <range>, <q-args>)
command! -bar -range MdTableFromTSV
      \ call mdtable#from_tsv(<line1>, <line2>, <range>)

" <Cmd> does not change the ':' register or the command-line history.
" In Visual mode, <Esc> first sets the '< and '> marks.
if has('nvim') || has('patch-8.2.1978')
  nnoremap <silent> <Plug>(mdtable-align) <Cmd>call mdtable#align()<CR>
  nnoremap <silent> <Plug>(mdtable-compact) <Cmd>call mdtable#compact()<CR>
  nnoremap <silent> <Plug>(mdtable-from-csv)
        \ <Cmd>call mdtable#from_csv(0, 0, 0, '')<CR>
  nnoremap <silent> <Plug>(mdtable-from-tsv)
        \ <Cmd>call mdtable#from_tsv(0, 0, 0)<CR>
  xnoremap <silent> <Plug>(mdtable-from-csv)
        \ <Esc><Cmd>call mdtable#from_csv(line("'<"), line("'>"), 2, '')<CR>
  xnoremap <silent> <Plug>(mdtable-from-tsv)
        \ <Esc><Cmd>call mdtable#from_tsv(line("'<"), line("'>"), 2)<CR>
else
  nnoremap <silent> <Plug>(mdtable-align) :<C-u>call mdtable#align()<CR>
  nnoremap <silent> <Plug>(mdtable-compact) :<C-u>call mdtable#compact()<CR>
  nnoremap <silent> <Plug>(mdtable-from-csv)
        \ :<C-u>call mdtable#from_csv(0, 0, 0, '')<CR>
  nnoremap <silent> <Plug>(mdtable-from-tsv)
        \ :<C-u>call mdtable#from_tsv(0, 0, 0)<CR>
  xnoremap <silent> <Plug>(mdtable-from-csv)
        \ :<C-u>call mdtable#from_csv(line("'<"), line("'>"), 2, '')<CR>
  xnoremap <silent> <Plug>(mdtable-from-tsv)
        \ :<C-u>call mdtable#from_tsv(line("'<"), line("'>"), 2)<CR>
endif

" Auto-align. The conditions are checked on each event, so that
" g:mdtable_auto_align can be changed at any time.
function! s:auto_align_enabled() abort
  return get(g:, 'mdtable_auto_align', 0) && &filetype ==# 'markdown'
endfunction

augroup mdtable
  autocmd!
  autocmd InsertEnter * if s:auto_align_enabled() | call mdtable#insert_enter() | endif
  autocmd InsertLeave * if s:auto_align_enabled() | call mdtable#insert_leave() | endif
augroup END

let &cpo = s:save_cpo
unlet s:save_cpo
