divert(-1)
# Macro Pulse: stateful GNU M4 macro processor fighter
define(`m_rng', `4217')
define(`m_dir', `0')
define(`m_leg', `0')

define(`dir_name', `ifelse($1,0,N,$1,1,E,$1,2,S,$1,3,W,$1,4,NE,$1,5,SE,$1,6,SW,NW)')

define(`nb_at', `ifelse($1,0,$2,$1,1,$3,$1,2,$4,$1,3,$5,$1,4,$6,$1,5,$7,$1,6,$8,$9)')

define(`pick_open', `ifelse(nb_at(eval($1%8),$2,$3,$4,$5,$6,$7,$8,$9),3,
  `ifelse($10,0,0,`pick_open(eval(($1+1)%8),$2,$3,$4,$5,$6,$7,$8,$9,eval($10-1))')',
  `eval($1%8)')')

# T(tick, x, y, w, h, n, e, s, wd, seed, energy, ne, se, sw, nw)
define(`T', `dnl
define(`m_rng', eval((m_rng * 1103 + $10 + $1 * 17 + 97) % 32749))dnl
ifelse(eval(m_rng < 0),1,`define(`m_rng', eval(0 - m_rng))')dnl
define(`m_leg', eval(m_leg + 1))dnl
ifelse(eval(m_leg >= 5 || nb_at(m_dir,$6,$7,$8,$9,$12,$13,$14,$15) == 3),1,
  `define(`m_leg', `0')define(`m_dir', pick_open(eval(m_rng % 8),$6,$7,$8,$9,$12,$13,$14,$15,7))')dnl
ifelse(eval($11 >= 8 && (m_rng % 4) == 0),1,`BURST',
  `ifelse(eval($11 >= 4 && (m_rng % 3) == 0),1,`DASH dir_name(m_dir)',
    `dir_name(m_dir)')')')
divert(0)dnl
