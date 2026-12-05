setlocal softtabstop=2 shiftwidth=2
setlocal textwidth=105
setlocal wrap

setlocal dictionary=/usr/share/dict/words

" Return the keys for starting a date header so that it always ends up
" separated by exactly one empty line from the text above, i.e. only add
" the leading newlines that aren't already there.
function! s:StartDateHeader() abort
    let l:line = line('.')
    if !empty(getline(l:line))
        return "o\<CR>"
    elseif l:line > 1 && !empty(getline(l:line - 1))
        return 'o'
    else
        return 'a'
    endif
endfunction

" Insert the current ISO date as a header.
nnoremap <expr> <Leader>* <SID>StartDateHeader() . '<C-R>=strftime("%Y-%m-%d")<CR><CR>----------<CR><CR><Esc>'
" With the weekday.
nnoremap <expr> <Leader><Leader>* <SID>StartDateHeader() . '<C-R>=strftime("%a %Y-%m-%d")<CR><CR>--------------<CR><CR><Esc>'

" Paste a Markdown link from the clipboard.
nnoremap <Leader>p a[](<C-R>=trim(@+)<CR>)<Esc>`[a
" Use a visual selection as the link text.
xmap <Leader>p <Plug>VSurround]%a(<C-R>=trim(@+)<CR>)<Esc>`[h

function! s:ToggleMarkdownPreview() abort
    if bufexists(get(b:, '_run_term', -1))
        execute 'bwipeout!' b:_run_term
    else
        call RunCommandInSplitTerm('go-grip --bounding-box=false --port "$(freeport)" ' . shellescape(expand('%:p')), 0.10)
    endif
endfunction

nnoremap <buffer> <Leader>e <Cmd>call <SID>ToggleMarkdownPreview()<CR>

" Prepend a securemodelines header that enables spell checking and undoes
" the default Markdown `textwidth` above, so the file won't be hard wrapped.
nnoremap <buffer> <Leader>M <Cmd>execute "normal! ggO<!-- vim: tw=0 spell -->"<Bar>noautocmd write<Bar>doautocmd SecureModeLines BufRead<Bar>normal! ``<CR>

command! -buffer SOT so ~/.vim/after/ftplugin/markdown.vim

let g:markdown_fenced_languages = [
    \ 'sh', 'shell=sh', 'bash', 'python', 'py=python', 'java', 'sql',
    \ 'javascript', 'js=javascript', 'typescript', 'ts=typescript', 'jsx=javascriptreact', 'tsx=typescriptreact',
    \ 'html', 'css', 'json', 'jsonc', 'yaml', 'mermaid'
\]

" Set the YAML frontmatter's `updated` key (the `modification-date-key` in zk's
" config) to the current ISO date, adding it right after `created` if it's missing.
" (`append()` keeps the cursor and the view on the same text by itself.)
function! s:SetUpdatedDate() abort
    if getline(1) !=# '---'
        echo 'No frontmatter'
        return
    endif
    let l:line = 'updated: ' . strftime('%Y-%m-%d')
    let l:created = 0
    for l:lnum in range(2, line('$'))
        let l:text = getline(l:lnum)
        if l:text ==# '---'
            break
        elseif l:text =~# '^updated:'
            call setline(l:lnum, l:line)
            return
        elseif l:text =~# '^created:'
            let l:created = l:lnum
        endif
    endfor
    if !l:created
        echo 'No created key in frontmatter'
        return
    endif
    call append(l:created, l:line)
endfunction

" Settings for `zk` notes.
if !empty(finddir('.zk', escape(expand('%:p:h'), ' ,') . ';'))
    setlocal softtabstop=4 shiftwidth=4  " Obsidian can only use 4-space indents.
    " Notes are the only place Finnish is written. Vim ships no Finnish spell
    " file, so the large `spell/fi.utf-8.spl` is self-built.
    " Makes sense to only load it when needed.
    setlocal spelllang=en_us,fi
    " Put the securemodeline to the YAML frontmatter instead of the file beginning.
    " It's cleaner and Obsidian won't otherwise even render the frontmatter.
    nnoremap <buffer> <Leader>M <Cmd>execute "normal! ggo# vim: tw=0 spell"<Bar>noautocmd write<Bar>doautocmd SecureModeLines BufRead<Bar>normal! ``<CR>
    " Set the frontmatter's `updated` date to today.
    nnoremap <buffer> <Leader>U <Cmd>call <SID>SetUpdatedDate()<CR>
endif

" Enable spell checking and line length checking when editing pull request body with GitHub CLI tool.
" The file is created as a temp file with a name like: 123456789.md
if expand('%:p') =~# '^\(/private\)\?' . $TMPDIR . '\d\+\.md$'
    setlocal formatoptions=jt
    setlocal spell
    setlocal textwidth=72
    setlocal colorcolumn=73
endif
