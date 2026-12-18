setlocal softtabstop=2 shiftwidth=2
setlocal textwidth=105
setlocal wrap

setlocal dictionary=/usr/share/dict/words

" Insert the current date as a setext header starting from the first column, and
" put the cursor on the empty line after it. Lines are set directly instead of
" typed, so they don't pick up the indent or list marker of e.g. a bullet above.
" The header always ends up separated by exactly one empty line from the text
" above, i.e. only add the leading empty lines that aren't already there.
function! s:InsertDateHeader(format) abort
    let l:date = strftime(a:format)
    let l:lines = [l:date, repeat('-', strchars(l:date)), '', '']
    let l:lnum = line('.')
    if !empty(getline(l:lnum))
        call insert(l:lines, '')
    elseif empty(getline(l:lnum - 1))  " Also true on line 1, as `getline(0)` is ''.
        " Write the date over the current empty line.
        call setline(l:lnum, remove(l:lines, 0))
    endif
    call append(l:lnum, l:lines)
    call cursor(l:lnum + len(l:lines), 1)
endfunction

" Insert the current ISO date as a header.
nnoremap <buffer> <Leader>* <Cmd>call <SID>InsertDateHeader('%Y-%m-%d')<CR>
" With the weekday.
nnoremap <buffer> <Leader><Leader>* <Cmd>call <SID>InsertDateHeader('%a %Y-%m-%d')<CR>

" Paste a Markdown link from the clipboard.
nnoremap <buffer> <Leader>p a[](<C-R>=trim(@+)<CR>)<Esc>`[a
" Use a visual selection as the link text.
xmap <buffer> <Leader>p <Plug>VSurround]%a(<C-R>=trim(@+)<CR>)<Esc>`[h

function! s:ToggleMarkdownPreview() abort
    if bufexists(get(b:, '_run_term', -1))
        execute 'bwipeout!' b:_run_term
    else
        call RunCommandInSplitTerm('go-grip --bounding-box=false --port "$(freeport)" ' . shellescape(expand('%:p')), 0.10)
    endif
endfunction

nnoremap <buffer> <Leader>e <Cmd>call <SID>ToggleMarkdownPreview()<CR>
" Toggle rendering the Markdown in the buffer itself (md-render.vim is off by default).
nnoremap <buffer> <Leader>w <Cmd>MdRender<CR>

" Prepend a securemodelines header that enables spell checking and undoes
" the default Markdown `textwidth` above, so the file won't be hard wrapped.
nnoremap <buffer> <Leader>M <Cmd>execute "normal! ggO<!-- vim: tw=0 spell -->"<Bar>noautocmd write<Bar>doautocmd SecureModeLines BufRead<Bar>normal! ``<CR>

command! -buffer SOT so ~/.vim/after/ftplugin/markdown.vim

let g:markdown_fenced_languages = [
    \ 'sh', 'shell=sh', 'bash', 'python', 'py=python', 'java', 'sql',
    \ 'javascript', 'js=javascript', 'typescript', 'ts=typescript', 'jsx=javascriptreact', 'tsx=typescriptreact',
    \ 'html', 'css', 'json', 'jsonc', 'yaml', 'mermaid'
\]

" Files whose `updated` date bump was declined, so it's only asked once per Vim session.
" (The `get()`, as this ftplugin is sourced again for every Markdown buffer.)
let s:updated_declined = get(s:, 'updated_declined', {})

" When saving a modified buffer, offer to set the YAML frontmatter's `updated` key
" (the `modification-date-key` in zk's config) to the current ISO date if it isn't
" already, adding it right after `created` if it's missing.
" (`append()` keeps the cursor and the view on the same text by itself.)
function! s:PromptUpdatedDate() abort
    let l:file = expand('<afile>:p')
    if !&modified || has_key(s:updated_declined, l:file) || getline(1) !=# '---'
        return
    endif
    let l:date = strftime('%Y-%m-%d')
    let l:line = 'updated: ' . l:date
    let l:updated = 0
    let l:created = 0
    for l:lnum in range(2, line('$'))
        let l:text = getline(l:lnum)
        if l:text ==# '---'
            break
        elseif l:text =~# '^updated:'
            let l:updated = l:lnum
        elseif l:text =~# '^created:'
            let l:created = l:lnum
        endif
    endfor
    " Nothing to do for a note that's already up to date or was created today.
    if !l:created || getline(l:updated) ==# l:line || getline(l:created) ==# 'created: ' . l:date
        return
    endif
    " `unsilent`, as the prompt would otherwise be hidden under the `silent write` of
    " a plain `:w` (see `SilentWrite` in vimrc).
    unsilent let l:answer = confirm('Set `updated` to today?', "&Yes\n&No", 1)
    if l:answer != 1
        let s:updated_declined[l:file] = 1
    elseif l:updated
        call setline(l:updated, l:line)
    else
        call append(l:created, l:line)
    endif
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
    augroup ZkUpdatedDate
        autocmd! * <buffer>
        autocmd BufWritePre <buffer> call <SID>PromptUpdatedDate()
    augroup END
endif

" Enable spell checking and line length checking when editing pull request body with GitHub CLI tool.
" The file is created as a temp file with a name like: 123456789.md
if expand('%:p') =~# '^\(/private\)\?' . $TMPDIR . '\d\+\.md$'
    setlocal formatoptions=jt
    setlocal spell
    setlocal textwidth=72
    setlocal colorcolumn=73
endif
