" CONSOLE LOG: <leader>g "

" console.log(<cursor>);
nnoremap <leader>gi $oconsole.log();<Esc>hi
nnoremap <leader>Gi _Oconsole.log();<Esc>hi
nnoremap <leader>GI _Oconsole.log();<Esc>hi

" console.log('<variable>:', <variable>);<cursor>
nnoremap <leader>g "zyiw$oconsole.log('<Esc>gpa:', <Esc>gpa);<Esc>
nnoremap <leader>G "zyiw_Oconsole.log('<Esc>gpa:', <Esc>gpa);<Esc>
" console.log('<cursor>');
nnoremap <leader>g' "zyi'$oconsole.log(`<Esc>gpa:`, <Esc>gpa);<Esc>
nnoremap <leader>g" "zyi"$oconsole.log(`<Esc>gpa:`, <Esc>gpa);<Esc>
nnoremap <leader>G' "zyi'_Oconsole.log(`<Esc>gpa:`, <Esc>gpa);<Esc>
nnoremap <leader>G" "zyi"_Oconsole.log(`<Esc>gpa:`, <Esc>gpa);<Esc>
" console.log(<inside parens>);<cursor>
nnoremap <leader>g( "zyi(%oconsole.log(`<Esc>gpa:`, <Esc>gpa);<Esc>
nnoremap <leader>g) "zyi(%oconsole.log(`<Esc>gpa:`, <Esc>gpa);<Esc>
nnoremap <leader>G( "zyi(_Oconsole.log(`<Esc>gpa:`, <Esc>gpa);<Esc>
nnoremap <leader>G) "zyi(_Oconsole.log(`<Esc>gpa:`, <Esc>gpa);<Esc>
" console.log(<inside square brackets>);<cursor>
nnoremap <leader>g[ "zya[%oconsole.log(`<Esc>gpa:`, <Esc>gpa);<Esc>
nnoremap <leader>g] "zya[%oconsole.log(`<Esc>gpa:`, <Esc>gpa);<Esc>
nnoremap <leader>G[ "zya[_Oconsole.log(`<Esc>gpa:`, <Esc>gpa);<Esc>
nnoremap <leader>G] "zya[%Oconsole.log(`<Esc>gpa:`, <Esc>gpa);<Esc>
" console.log(<inside brackets>);<cursor>
nnoremap <leader>g{ "zya{%oconsole.log(`<Esc>gpa:`, <Esc>gpa);<Esc>
nnoremap <leader>g} "zya{%$oconsole.log(`<Esc>gpa:`, <Esc>gpa);<Esc>
nnoremap <leader>G{ "zya{_Oconsole.log(`<Esc>gpa:`, <Esc>gpa);<Esc>
nnoremap <leader>G} "zya{_Oconsole.log(`<Esc>gpa:`, <Esc>gpa);<Esc>
" console.log(<selection>);<cursor>
vnoremap <leader>g "zy$oconsole.log(`<Esc>gpa:`, <Esc>gpa);<Esc>
vnoremap <leader>G "zy_Oconsole.log(`<Esc>gpa:`, <Esc>gpa);<Esc>

nnoremap <leader>p biJSON.stringify(<Esc>ea, null, 2)<Esc>


" CHAI TESTING: <leader>c "
" describe('<cursor>', () => {
"
" });
nnoremap <leader>cd odescribe('', () => {<CR><CR>});<Esc>kk_f'a

" it('<cursor>', () => {
"
" });
nnoremap <leader>ci oit('', async () => {<CR><CR>});<Esc>kk_f'a

" beforeEach(() => { 
"   <cursor>
" });
nnoremap <leader>cb obeforeEach(async () => {<CR>});<Esc>ko

" afterEach(() => {
"   <cursor>
" });
nnoremap <leader>ca oafterEach(async () => {<CR>});<Esc>ko

" expect 
nnoremap <leader>ce oexpect()<Esc>i

" to equal
nnoremap <leader>cte f)a.toEqual();<Esc>hi
" not to equal
nnoremap <leader>cnte f)a.not.toBe();<Esc>hi
nnoremap <leader>ctne f)a.not.toBe();<Esc>hi
" to throw
nnoremap <leader>ctt f)a.toThrow();<Esc>hi
" not to trow
nnoremap <leader>cntt f)a.not.toThrow();<Esc>hi
nnoremap <leader>ctnt f)a.not.toThrow();<Esc>hi

" expect to include
" to include
nnoremap <leader>cti f)a.toContain();<Esc>hi
" not to include
nnoremap <leader>cnti f)a.not.toContain();<Esc>hi
nnoremap <leader>ctni f)a.not.toContain();<Esc>hi

" break object up into separate lines
function! KeepGoing()
  let savedPosition = getcurpos()
  call search(",", "", line('.'))
  let nextComma = col(".")
  call setpos(".", savedPosition)
  call search("}", "", line('.'))
  let nextBrace = col(".")
  call setpos(".", savedPosition)
  return nextComma < nextBrace
endfunction

function! SplitObject()
  call search("{", "bcsWz", line('.'))
  put ""
  while KeepGoing()
    call search(",", "", line('.'))
    put ""
  endwhile
  call search("}", "cWz", line('.'))
  put ""
endfunction

" nnoremap <leader>{ :call SplitObject()<CR>
" nnoremap <leader>} :call SplitObject()<CR>

" handle absolute paths for gf

" import this file yanked yanked
function! GetFile()
  let savedPosition = getpos(".")
  let foundExport = search("export", "bcW")
  if !foundExport
    call setpos('.', savedPosition)
    echo "Could not import this file because could not find export"
    return
  else
    let file = expand('%:p')
    let finalFile = file
    let rk = "/resource-kit/"
    if file =~ rk
      let finalFile = '/imports/resource-kit/' . split(file, rk)[1]
    endif
    if search("=", "W", foundExport)
      " move backwards a word
      let foundWord = search('\<', "b", foundExport)
      if foundWord
        if search("default", "bn", foundExport) == foundExport " is default export
          let variable = expand("<cword>")
        else
          let variable = "{ " . expand("<cword>") . " }"
        endif
      else
        call setpos('.', savedPosition)
        echo "Could not import this file because could not find this function's name"
        return
      endif
    else
      if search("{", "n", foundExport) " found export object
        call setpos('.', savedPosition)
        let variable = "{ " . expand("<cword>") . " }"
      else
        normal g$
        let foundWord = search('\<', "b", foundExport)
        if foundWord
          let isDefault = search("default", "bn", foundExport)
          if isDefault
            let variable = expand("<cword>")
          else
            let variable = "{ " . expand("<cword>") . " }"
          endif
        else
          call setpos('.', savedPosition)
          echo "Could not import this file because could not find this function's name"
          return
        endif
      endif
    endif
    let importStr = "import " . variable . " from '" . finalFile . "';"
    let @" = "\n" . importStr
    echo importStr
  endif
endfunction
nnoremap <leader>i :call GetFile()<CR>

" show all usage
function! ShowUsage()
  let file = expand('%:t:r')
  execute "ProjectRootExe Ag 'import .* \'.*/" . file . "\''"
endfunction
nnoremap <leader>u :call ShowUsage()<CR>

