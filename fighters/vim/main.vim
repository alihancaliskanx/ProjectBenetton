" Zigzag Cursor: Vimscript fighter using native srand()/rand() over stdioopen
let g:rng = srand()
let g:dir = rand(g:rng) % 4
let g:steps = 0
let g:dirs = ['N', 'E', 'S', 'W', 'NE', 'SE', 'SW', 'NW']

function! s:PickMove(line) abort
  let l:parts = split(a:line)
  if len(l:parts) < 12
    return 'STAY'
  endif
  let l:nb = [
        \ str2nr(l:parts[6]),
        \ str2nr(l:parts[7]),
        \ str2nr(l:parts[8]),
        \ str2nr(l:parts[9]),
        \ str2nr(l:parts[12]),
        \ str2nr(l:parts[13]),
        \ str2nr(l:parts[14]),
        \ str2nr(l:parts[15])
        \ ]
  let l:energy = str2nr(l:parts[11])

  if l:energy >= 10 && (rand(g:rng) % 100) < 40
    return 'SPECIAL'
  endif

  let g:steps += 1
  if g:steps >= 4 || l:nb[g:dir] == 3
    let g:steps = 0
    let l:cands = []
    for l:i in range(0, 7)
      if l:nb[l:i] != 3
        call add(l:cands, l:i)
      endif
    endfor
    if empty(l:cands)
      return 'STAY'
    endif
    let g:dir = l:cands[rand(g:rng) % len(l:cands)]
  endif

  if l:energy >= 4 && l:nb[g:dir] != 3 && (rand(g:rng) % 100) < 35
    return 'DASH ' . g:dirs[g:dir]
  endif
  return g:dirs[g:dir]
endfunction

function! OnStdin(id, data, event) abort
  if a:data ==# ['']
    qall!
  endif
  for l:line in a:data
    if l:line !=# ''
      let l:cmd = s:PickMove(l:line)
      call chansend(g:io, l:cmd . "\n")
    endif
  endfor
endfunction

let g:io = stdioopen({'on_stdin': 'OnStdin'})
