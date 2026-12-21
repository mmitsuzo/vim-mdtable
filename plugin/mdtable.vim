" plugin/mdtable.vim - Align and compact Markdown tables.

if exists('g:loaded_mdtable')
  finish
endif
let g:loaded_mdtable = 1

let s:save_cpo = &cpo
set cpo&vim

command! -bar MdTableAlign call mdtable#align()
command! -bar MdTableCompact call mdtable#compact()

" <Cmd> does not change the ':' register or the command-line history.
if has('nvim') || has('patch-8.2.1978')
  nnoremap <silent> <Plug>(mdtable-align) <Cmd>call mdtable#align()<CR>
  nnoremap <silent> <Plug>(mdtable-compact) <Cmd>call mdtable#compact()<CR>
else
  nnoremap <silent> <Plug>(mdtable-align) :<C-u>call mdtable#align()<CR>
  nnoremap <silent> <Plug>(mdtable-compact) :<C-u>call mdtable#compact()<CR>
endif

let &cpo = s:save_cpo
unlet s:save_cpo
