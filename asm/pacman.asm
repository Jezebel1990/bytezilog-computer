; ============================================================
; BYTEZILOG - PAC-MAN
; Processador: Zilog Z80
; Saida: terminal serial ANSI
; Montador: Pasmo
;
; Modulo incluido por asm/boot.asm. O vetor de reset, a inicializacao
; da CPU e a pilha pertencem ao boot.asm.
;
; Regras preservadas:
;   '.' = ponto; ao comer o ultimo ponto, a partida reinicia.
;   '*' = pilula de poder; torna os fantasmas vivos vulneraveis por 6 s.
;   'C' = jogador; 'M' = fantasmas.
;   W/A/S/D ou setas = mover; R = reiniciar; Q = sair.
;
; Dependencias externas deste modulo:
;   serial_try_receive: retorna A=caractere e CY=1 se recebeu;
;                       retorna CY=0 se nao ha caractere disponivel.
;   serial_send: transmite o caractere recebido em A.
;   timer_power_poll e timer_move_poll: implementadas neste arquivo
;   como temporizadores por software, calibrados para clock de 4 MHz.
; A comunicacao serial continua dependendo do modulo serial.asm.
; ============================================================

POWER_SECONDS equ 6
POWER_TICK_MS equ 30
POWER_TICKS   equ POWER_SECONDS*1000/POWER_TICK_MS
MOVE_TICK_MS  equ 180

px         equ 0x9200
py         equ 0x9201
pdir       equ 0x9202
pnext      equ 0x9203
lives      equ 0x9204
score      equ 0x9205
gleft      equ 0x9207
state      equ 0x9208
pause      equ 0x9209
tickc      equ 0x920A
esc_state  equ 0x920B
hud_dirty  equ 0x920C
cellx      equ 0x920D
celly      equ 0x920E
oldx       equ 0x920F
oldy       equ 0x9210
gm_rec     equ 0x9212
gm_x       equ 0x9214
gm_y       equ 0x9215
gm_dir     equ 0x9216
best_dist  equ 0x9217
best_dir   equ 0x9218
cand       equ 0x9219
gi         equ 0x921A
dotsleft   equ 0x921B
lvlup      equ 0x921D           ; 1 = partida terminou (todos os pontos), reinicia apos a pausa
msgtimer   equ 0x921E
gcount     equ 0x921F
gtab       equ 0x9220
ptimer     equ 0x9402           ; ticks restantes do modo magico (0 = inativo)
gm_vul     equ 0x9403           ; M em movimento esta vulneravel? (2 = sim)
move_divider equ 0x9404          ; contador para gerar um movimento a cada 6 ciclos
MAP        equ 0x9000

pacman_start:
        xor a
        ld (move_divider),a
        call init_game
main_loop:
        call read_input
        call timer_power_poll       ; A = unidades de 30 ms transcorridas
        or a
        call nz,power_tick
        call timer_move_poll        ; A != 0 quando chega o passo do jogo
        or a
        jr z,main_loop
        call game_tick
        jr main_loop
restart:
        jp pacman_start
quit:
        ld hl,s_quit
        call puts
        halt
init_game:
        ld hl,map_rom
        ld de,MAP
        ld bc,0x160
        ldir
        call count_dots
        xor a
        ld (lvlup),a
        ld (state),a
        ld (pause),a
        ld (tickc),a
        ld (esc_state),a
        ld (hud_dirty),a
        ld (msgtimer),a
        ld (ptimer),a               ; sem efeito de pilula
        ld hl,0
        ld (score),hl
        ld a,3
        ld (lives),a
        ld a,3
        ld (gcount),a
        ld (gleft),a
        call init_ghosts
        call place_player
        ld hl,s_init
        call puts
        call draw_map
        call draw_hud
        ret
place_player:
        ld a,10
        ld (px),a
        ld a,9
        ld (py),a
        ld a,4
        ld (pdir),a
        ld (pnext),a
        ret
init_ghosts:
        ld a,(gcount)
        ld l,a
        ld h,0
        add hl,hl
        add hl,hl
        ld b,h
        ld c,l
        ld hl,gstart
        ld de,gtab
        ldir
        ret
reset_ghosts:
        ld hl,gstart
        ld de,gtab
        ld a,(gcount)
        ld b,a
l_009d:
        ld a,(hl)
        ld (de),a
        inc hl
        inc de
        ld a,(hl)
        ld (de),a
        inc hl
        inc de
        ld a,(hl)
        ld (de),a
        inc hl
        inc de
        inc hl
        inc de
        djnz l_009d
        ret
read_input:
        call serial_try_receive
        ret nc
        ld b,a
        ld a,(esc_state)
        or a
        jr z,l_00fa
        cp 1
        jr z,l_00ed
        ld a,b
        cp 0x1b
        jr z,l_00ff
        cp 0x20
        jr c,l_010f
        cp 0x40
        jr c,read_input
        xor a
        ld (esc_state),a
        ld a,b
        ld e,3
        cp 0x41
        jr z,l_013d
        ld e,2
        cp 0x42
        jr z,l_013d
        ld e,0
        cp 0x43
        jr z,l_013d
        ld e,1
        cp 0x44
        jr z,l_013d
        jp read_input
l_00ed:
        ld a,b
        cp 0x5b
        jr z,l_0107
        cp 0x4f
        jr z,l_0107
        xor a
        ld (esc_state),a
l_00fa:
        ld a,b
        cp 0x1b
        jr nz,l_0116
l_00ff:
        ld a,1
        ld (esc_state),a
        jp read_input
l_0107:
        ld a,2
        ld (esc_state),a
        jp read_input
l_010f:
        xor a
        ld (esc_state),a
        jp read_input
l_0116:
        or 0x20
        ld e,0
        cp 0x64
        jr z,l_013d
        ld e,1
        cp 0x61
        jr z,l_013d
        ld e,2
        cp 0x73
        jr z,l_013d
        ld e,3
        cp 0x77
        jr z,l_013d
        cp 0x71
        jp z,quit
        cp 0x72
        jp z,restart
        jp read_input
l_013d:
        ld a,e
        ld (pnext),a
        jp read_input
game_tick:
        ld a,(state)
        or a
        ret nz
        ld a,(pause)
        or a
        jr z,l_015e
        dec a
        ld (pause),a
        ret nz
        ld a,(lvlup)
        or a
        jp nz,new_round
        jp respawn
l_015e:
        call player_tick
        ld a,(state)
        or a
        jr nz,l_0172                ; game over: M param
        ld a,(pause)
        or a
        jr nz,l_0172
        ld a,(tickc)
        xor 1
        ld (tickc),a
        call nz,ghosts_tick
l_0172:
        ld a,(msgtimer)
        or a
        jr z,l_0184
        dec a
        ld (msgtimer),a
        jr nz,l_0184
        ld hl,s_clear
        call puts
l_0184:
        ld a,(hud_dirty)
        or a
        jr z,l_0191
        xor a
        ld (hud_dirty),a
        call draw_hud
l_0191:
        ld a,(state)
        cp 1
        ret nz
        ld hl,s_over
        jp puts
new_round:                          ; reinicia a partida (mapa, pontos, '*', M e C); mantem pontos e vidas
        xor a
        ld (lvlup),a
        ld (ptimer),a               ; zera o modo especial
        ld (tickc),a
        ld (msgtimer),a
        ld hl,map_rom
        ld de,MAP
        ld bc,0x160
        ldir                        ; restaura '.' e os 4 '*'
        ld a,3
        ld (gcount),a
        ld (gleft),a
        call init_ghosts            ; M voltam ao inicio, vivos e com a cor normal
        call count_dots
        call place_player
        ld hl,s_clear
        call puts
        call draw_hud
        jp draw_map
count_dots:
        ld hl,MAP
        ld bc,0x160
        ld d,0
l_01da:
        ld a,(hl)
        cp 0x2e
        jr nz,l_01e0
        inc d
l_01e0:
        inc hl
        dec bc
        ld a,b
        or c
        jr nz,l_01da
        ld a,d
        ld (dotsleft),a
        ret
check_level:
        ld a,(dotsleft)             ; partida termina quando o ultimo '.' foi comido
        or a
        ret nz
        ld a,(state)
        or a
        ret nz                      ; game over tem prioridade
        ld a,1
        ld (lvlup),a
        ld a,8
        ld (pause),a
        ld hl,s_lvl
        jp puts
respawn:
        call place_player           ; o modo especial NAO e cancelado aqui: so o relogio o encerra
        call reset_ghosts
        ld hl,s_clear
        call puts
        jp draw_map
player_tick:
        ld a,(pnext)
        cp 4
        jr z,l_0242
        ld a,(px)
        ld b,a
        ld a,(py)
        ld c,a
        ld a,(pnext)
        call apply_dir
        call check_wall
        jr z,l_0242
        ld a,(pnext)
        ld (pdir),a
l_0242:
        ld a,(pdir)
        cp 4
        ret z
        ld a,(px)
        ld b,a
        ld a,(py)
        ld c,a
        ld a,(pdir)
        call apply_dir
        call check_wall
        jr nz,l_0261
        ld a,4
        ld (pdir),a
        ret
l_0261:
        ld a,(px)
        ld (oldx),a
        ld a,(py)
        ld (oldy),a
        ld a,b
        ld (px),a
        ld a,c
        ld (py),a
        call tile_addr
        ld a,(hl)
        cp 0x2e
        jr z,pt_dot
        cp 0x2a                     ; '*' pilula de poder
        jr nz,l_028c
        ld (hl),0x20                ; a pilula some depois de consumida
        ld de,50
        call add_score
        call power_on
        ld a,10
        ld (msgtimer),a
        ld hl,s_pow
        call puts
        jr l_028c
pt_dot:
        ld (hl),0x20
        ld de,10
        call add_score
        ld a,(dotsleft)
        dec a
        ld (dotsleft),a
l_028c:
        call eat_ghost
        call check_level
        ld a,(oldx)
        ld b,a
        ld a,(oldy)
        ld c,a
        call draw_cell
        ld a,(px)
        ld b,a
        ld a,(py)
        ld c,a
        jp draw_cell
eat_ghost:
        ld hl,gtab
        ld a,(gcount)
        ld b,a
l_02af:
        push hl
        ld a,(px)
        cp (hl)
        jr nz,l_02c6
        inc hl
        ld a,(py)
        cp (hl)
        jr nz,l_02c6
        inc hl
        inc hl
        ld a,(hl)
        or a
        jr z,l_02c6                 ; M ja eliminado: ignora
        cp 2
        jr z,eg_kill                ; vulneravel: o C come o M
        pop hl                      ; M NORMAL: o C encostou nele -> o C morre
        jp player_hit
eg_kill:
        call kill_ghost
l_02c6:
        pop hl
        inc hl
        inc hl
        inc hl
        inc hl
        djnz l_02af
        ret
kill_ghost:
        ld (hl),0
        ld de,0x64
        call add_score
        ld a,(gleft)
        dec a
        ld (gleft),a
        ld a,10
        ld (msgtimer),a
        ld hl,s_eat
        jp puts
add_score:
        push hl
        ld hl,(score)
        add hl,de
        ld (score),hl
        ld a,1
        ld (hud_dirty),a
        pop hl
        ret
ghosts_tick:
        xor a
        ld (gi),a
l_02fb:
        ld a,(gi)
        ld hl,gcount
        cp (hl)
        ret nc
        call ghost_addr
        inc hl
        inc hl
        inc hl
        ld a,(hl)
        or a
        jr z,l_031d
        ld a,(gi)
        call ghost_move
        ld a,(state)
        or a
        ret nz
        ld a,(pause)
        or a
        ret nz
l_031d:
        ld a,(gi)
        inc a
        ld (gi),a
        jr l_02fb
ghost_addr:
        push de
        ld l,a
        ld h,0
        add hl,hl
        add hl,hl
        ld de,gtab
        add hl,de
        pop de
        ret
ghost_move:
        call ghost_addr
        ld (gm_rec),hl
        ld a,(hl)
        ld (gm_x),a
        inc hl
        ld a,(hl)
        ld (gm_y),a
        inc hl
        ld a,(hl)
        ld (gm_dir),a
        inc hl
        ld a,(hl)                   ; 1 = normal, 2 = vulneravel
        ld (gm_vul),a
        ld a,0xff
        ld (best_dist),a
        ld (best_dir),a
        xor a
        ld (cand),a
l_0352:
        ld a,(gm_dir)
        xor 1
        ld b,a
        ld a,(cand)
        cp b
        jr z,l_0396
        ld a,(gm_x)
        ld b,a
        ld a,(gm_y)
        ld c,a
        ld a,(cand)
        call apply_dir
        call check_wall
        jr z,l_0396
        ld a,(px)
        sub b
        jr nc,l_0379
        neg
l_0379:
        ld d,a
        ld a,(py)
        sub c
        jr nc,l_0382
        neg
l_0382:
        add a,d
        ld d,a
        ld a,(gm_vul)               ; vulneravel: foge (maior distancia vira "menor")
        cp 2
        jr nz,gm_cmp
        ld a,254
        sub d
        ld d,a
gm_cmp:
        ld a,(best_dist)
        cp d
        jr c,l_0396
        jr z,l_0396
        ld a,d
        ld (best_dist),a
        ld a,(cand)
        ld (best_dir),a
l_0396:
        ld a,(cand)
        inc a
        ld (cand),a
        cp 4
        jr nz,l_0352
        ld a,(best_dir)
        cp 0xff
        jr nz,l_03c5
        ld a,(gm_dir)
        cp 4
        ret nc
        xor 1
        ld e,a
        ld a,(gm_x)
        ld b,a
        ld a,(gm_y)
        ld c,a
        ld a,e
        call apply_dir
        call check_wall
        ret z
        ld a,e
        ld (best_dir),a
l_03c5:
        ld a,(gm_x)
        ld b,a
        ld a,(gm_y)
        ld c,a
        ld a,(best_dir)
        call apply_dir
        ld hl,(gm_rec)
        ld a,b
        ld (hl),a
        inc hl
        ld a,c
        ld (hl),a
        inc hl
        ld a,(best_dir)
        ld (hl),a
        push bc
        ld a,(gm_x)
        ld b,a
        ld a,(gm_y)
        ld c,a
        call draw_cell
        pop bc
        call draw_cell
        ld a,(px)
        cp b
        ret nz
        ld a,(py)
        cp c
        ret nz
        ld a,(gm_vul)
        cp 2
        jr z,gm_kill                ; M vulneravel encostou no C: o M e eliminado
        jp player_hit               ; M NORMAL encostou no C (em qualquer sentido): o C morre
gm_kill:
        ld hl,(gm_rec)
        inc hl
        inc hl
        inc hl
        call kill_ghost
        jp draw_cell
player_hit:
        ld a,(lives)
        dec a
        ld (lives),a
        ld a,1
        ld (hud_dirty),a
        ld a,(lives)
        or a
        jr nz,l_042d
        ld a,1
        ld (state),a
        ret
l_042d:
        ld a,8
        ld (pause),a
        ld hl,s_hit
        jp puts
tile_addr:
        push de
        ld h,0
        ld l,c
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        ld de,MAP
        add hl,de
        ld e,b
        ld d,0
        add hl,de
        pop de
        ret
check_wall:
        call tile_addr
        ld a,(hl)
        cp 0x23
        ret
apply_dir:
        push hl
        push de
        ld e,a
        ld d,0
        ld hl,dxtab
        add hl,de
        ld a,(hl)
        add a,b
        ld b,a
        ld hl,dytab
        add hl,de
        ld a,(hl)
        add a,c
        ld c,a
        pop de
        pop hl
        ret
draw_map:
        xor a
        ld (celly),a
l_046c:
        ld a,(celly)
        add a,4
        ld b,a
        ld c,1
        call goto
        xor a
        ld (cellx),a
l_047b:
        call cell_out
        ld a,(cellx)
        inc a
        ld (cellx),a
        cp 0x15
        jr nz,l_047b
        ld a,(celly)
        inc a
        ld (celly),a
        cp 11
        jr nz,l_046c
        ret
draw_cell:
        push af
        push bc
        push de
        push hl
        ld a,b
        ld (cellx),a
        ld a,c
        ld (celly),a
        add a,4
        ld b,a
        ld a,(cellx)
        add a,a
        inc a
        ld c,a
        call goto
        call cell_out
        pop hl
        pop de
        pop bc
        pop af
        ret
cell_out:
        ld hl,gtab
        ld a,(gcount)
        ld b,a
        ld c,0
l_04be:
        ld a,(hl)
        ld d,a
        inc hl
        ld a,(hl)
        ld e,a
        inc hl
        inc hl
        ld a,(hl)
        inc hl
        or a
        jr z,l_04f3
        ld a,(cellx)
        cp d
        jr nz,l_04f3
        ld a,(celly)
        cp e
        jr nz,l_04f3
        dec hl                      ; HL apontava depois do byte "vivo"
        ld a,(hl)
        cp 2
        jr nz,co_normal
        ld hl,c_vul                 ; M vulneravel: cor azul
        call puts
        ld a,0x4d
        jp l_0545
co_normal:
        ld a,c
l_04d7:
        cp 3
        jr c,l_04df
        sub 3
        jr l_04d7
l_04df:
        add a,a
        ld e,a
        ld d,0
        ld hl,gcol
        add hl,de
        ld e,(hl)
        inc hl
        ld d,(hl)
        ex de,hl
        call puts
        ld a,0x4d
        jp l_0545
l_04f3:
        inc c
        djnz l_04be
        ld a,(px)
        ld hl,cellx
        cp (hl)
        jr nz,l_0513
        ld a,(py)
        ld hl,celly
        cp (hl)
        jr nz,l_0513
        ld a,(tickc)                ; jogador: sempre a letra 'C' (amarela)
        and 1
        ld hl,c_pl                  ; boca aberta = amarelo brilhante
        jr z,co_pl_go
        ld hl,c_pl2                 ; boca fechada = amarelo normal
co_pl_go:
        call puts
        ld a,0x43
        call putc
        ld a,0x20                   ; 2a coluna da celula: so espaco (sem simbolos)
        jp putc
l_0513:
        ld a,(cellx)
        ld b,a
        ld a,(celly)
        ld c,a
        call tile_addr
        ld a,(hl)
        cp 0x23
        jr nz,l_052e
        ld hl,c_wall
        call puts
        ld a,0x20
        jp l_0545
l_052e:
        cp 0x2e
        jr nz,l_053d
        ld hl,c_dot
        call puts
        ld a,0x2e
        jp l_0545
l_053d:
        cp 0x2a                     ; '*' pilula de poder (verde)
        jr nz,co_blank
        ld hl,c_pow
        call puts
        ld a,0x2a
        jp l_0545
co_blank:
        ld hl,c_reset
        call puts
        ld a,0x20
l_0545:
        call putc
        ld a,0x20
        jp putc
; ---------------- pilula de poder ----------------
; TODOS os M vivos ficam vulneraveis (vivo = 2) e o relogio de 6 s e (re)iniciado
power_on:
        ld a,POWER_TICKS            ; outra '*' durante o efeito recomeca os 6 s
        ld (ptimer),a
        ld hl,gtab
        ld a,(gcount)
        ld b,a
po_loop:
        push bc
        push hl
        ld a,(hl)
        ld d,a                      ; d = x do M
        inc hl
        ld a,(hl)
        ld e,a                      ; e = y do M
        inc hl
        inc hl
        ld a,(hl)                   ; vivo?
        or a
        jr z,po_next                ; eliminado: continua eliminado
        cp 2
        jr z,po_next                ; ja esta azul
        ld (hl),2
        ld b,d
        ld c,e
        call draw_cell              ; redesenha o M na cor de vulneravel
po_next:
        pop hl
        pop bc
        inc hl
        inc hl
        inc hl
        inc hl
        djnz po_loop
        ret

; movimento nem de estado do jogo; so desconta o tempo restante e nunca bloqueia
power_tick:
        ld b,a
        ld a,(ptimer)
        or a
        ret z                       ; modo especial inativo
        sub b
        jr c,power_end              ; acabou o tempo
        jr z,power_end
        ld (ptimer),a
        ret
; encerra o efeito: M vulneraveis (2) voltam a normal (1) e sao redesenhados.
; M eliminados (0) continuam eliminados: so os que estao em 2 sao tocados.
power_end:
        xor a
        ld (ptimer),a
        ld hl,gtab
        ld a,(gcount)
        ld b,a
pe_loop:
        push bc
        push hl
        ld a,(hl)
        ld d,a
        inc hl
        ld a,(hl)
        ld e,a
        inc hl
        inc hl
        ld a,(hl)
        cp 2
        jr nz,pe_next
        ld (hl),1
        ld b,d
        ld c,e
        call draw_cell
pe_next:
        pop hl
        pop bc
        inc hl
        inc hl
        inc hl
        inc hl
        djnz pe_loop
        ret

; ============================================================
; TEMPORIZADORES POR SOFTWARE (Z80 a aproximadamente 4 MHz)
; timer_power_poll: aguarda aproximadamente 30 ms e retorna A=1.
; timer_move_poll: retorna A=1 a cada 6 consultas (aprox. 180 ms);
;                  nas demais consultas retorna A=0.
; Nao usa portas de I/O nem temporizadores do Wokwi.
; A temporizacao real fica um pouco maior devido ao processamento
; do jogo e a transmissao serial executados entre as consultas.
; ============================================================
timer_power_poll:
        push bc
        ld c,36
timer_delay_outer:
        ld b,0
timer_delay_inner:
        djnz timer_delay_inner
        dec c
        jr nz,timer_delay_outer
        pop bc
        ld a,1
        ret

timer_move_poll:
        ld a,(move_divider)
        inc a
        cp 6
        jr c,timer_move_wait
        xor a
        ld (move_divider),a
        ld a,1
        ret
timer_move_wait:
        ld (move_divider),a
        xor a
        ret


draw_hud:
        ld hl,s_hud1
        call puts
        ld hl,(score)
        call print5
        ld hl,s_hud2
        call puts
        ld a,(lives)
        add a,0x30
        call putc
        ld hl,s_hud_f
        call puts
        ld a,(gleft)
        call put_dec8
        ld hl,s_hud3
        jp puts
print5:
        ld de,0x2710
        call pdig
        ld de,0x3e8
        call pdig
        ld de,0x64
        call pdig
        ld de,10
        call pdig
        ld a,l
        add a,0x30
        jp putc
pdig:
        ld b,0x30
l_05a5:
        ld a,l
        sub e
        ld c,a
        ld a,h
        sbc a,d
        jr c,l_05b1
        ld h,a
        ld l,c
        inc b
        jr l_05a5
l_05b1:
        ld a,b
        jp putc
goto:
        ld a,0x1b
        call putc
        ld a,0x5b
        call putc
        ld a,b
        call put_dec8
        ld a,0x3b
        call putc
        ld a,c
        call put_dec8
        ld a,0x48
        jp putc
put_dec8:
        push de
        ld d,0x30
l_05d4:
        cp 10
        jr c,l_05dd
        sub 10
        inc d
        jr l_05d4
l_05dd:
        push af
        ld a,d
        cp 0x30
        jr z,l_05e6
        call putc
l_05e6:
        pop af
        add a,0x30
        call putc
        pop de
        ret
putc:
        jp serial_send
puts:
        ld a,(hl)
        or a
        ret z
        call putc
        inc hl
        jr puts

dxtab:  db 1,255,0,0
dytab:  db 0,0,1,255

gstart:
        db 8,5,4,1
        db 12,5,4,1
        db 10,3,4,1
        db 1,1,4,1
        db 19,1,4,1
        db 2,1,4,1
        db 18,1,4,1
        db 1,2,4,1
        db 19,2,4,1
        db 3,1,4,1
        db 17,1,4,1
        db 1,3,4,1
        db 19,3,4,1
        db 4,1,4,1
        db 16,1,4,1
        db 2,3,4,1
        db 18,3,4,1
        db 1,4,4,1
        db 19,4,4,1
        db 5,1,4,1
        db 15,1,4,1
        db 3,3,4,1
        db 17,3,4,1
        db 1,5,4,1
        db 19,5,4,1
        db 6,1,4,1
        db 14,1,4,1
        db 5,2,4,1
        db 15,2,4,1
        db 4,3,4,1
        db 16,3,4,1
        db 2,5,4,1
        db 18,5,4,1
        db 1,6,4,1
        db 19,6,4,1
        db 7,1,4,1
        db 13,1,4,1
        db 5,3,4,1
        db 15,3,4,1
        db 3,5,4,1
        db 17,5,4,1
        db 1,7,4,1
        db 19,7,4,1
        db 8,1,4,1
        db 12,1,4,1
        db 6,3,4,1
        db 14,3,4,1
        db 5,4,4,1
        db 15,4,4,1
        db 4,5,4,1
        db 16,5,4,1
        db 2,7,4,1
        db 18,7,4,1
        db 1,8,4,1
        db 19,8,4,1
        db 9,1,4,1
        db 11,1,4,1
        db 7,3,4,1
        db 13,3,4,1
        db 5,5,4,1
        db 15,5,4,1
        db 3,7,4,1
        db 17,7,4,1
        db 1,9,4,1
        db 19,9,4,1
        db 9,2,4,1
        db 11,2,4,1
        db 8,3,4,1
        db 12,3,4,1
        db 7,4,4,1
        db 13,4,4,1
        db 5,6,4,1
        db 15,6,4,1
        db 4,7,4,1
        db 16,7,4,1
        db 2,9,4,1
        db 18,9,4,1
        db 9,3,4,1
        db 11,3,4,1
        db 7,5,4,1
        db 13,5,4,1
        db 5,7,4,1
        db 15,7,4,1
        db 3,9,4,1
        db 17,9,4,1
        db 7,6,4,1
        db 13,6,4,1
        db 6,7,4,1
        db 14,7,4,1
        db 5,8,4,1
        db 15,8,4,1
        db 4,9,4,1
        db 16,9,4,1
        db 9,5,4,1
        db 11,5,4,1
        db 7,7,4,1
        db 13,7,4,1
        db 5,9,4,1
        db 15,9,4,1

gcol:   dw c_g0,c_g1,c_g2

c_wall:   db 27,"[0;44m",0
c_reset:  db 27,"[0m",0
c_dot:    db 27,"[0;37m",0
c_pow:    db 27,"[0;32m",0
c_vul:    db 27,"[0;34m",0
c_pl:     db 27,"[1;33m",0
c_pl2:    db 27,"[0;33m",0
c_g0:     db 27,"[1;31m",0
c_g1:     db 27,"[1;35m",0
c_g2:     db 27,"[1;36m",0
s_init:   db 27,"[0m",27,"[2J",27,"[H",27,"[?25l",27,"[?1l",27,"[2;1H",27,"[0;36mW/A/S/D ou setas: mover   R: reiniciar   Q: sair",27,"[0m",27,"[3;1H",27,"[0;37mC = voce  M = fantasma (te mata)  * = pilula:  magia",27,"[0m",0
s_hud1:   db 27,"[1;1H",27,"[1;33mPAC-MAN",27,"[0;37m   PONTOS ",27,"[1;37m",0
s_hud2:   db 27,"[0;37m   VIDAS ",27,"[1;33m",0
s_hud_f:  db 27,"[0;37m   FANTASMAS ",27,"[1;31m",0
s_hud3:   db 27,"[0m",27,"[K",0
s_pow:    db 27,"[16;1H",27,"[1;32mPILULA! Fantasmas vulneraveis por 6 s",27,"[0m",27,"[K",0
s_eat:    db 27,"[16;1H",27,"[1;32mVoce comeu um M! +100",27,"[0m",27,"[K",0
s_hit:    db 27,"[16;1H",27,"[1;31mO fantasma te pegou!",27,"[0m",27,"[K",0
s_clear:  db 27,"[16;1H",27,"[0m",27,"[K",0
s_lvl:    db 27,"[16;1H",27,"[1;32mTODOS OS PONTOS! Nova partida...",27,"[0m",27,"[K",0
s_over:   db 27,"[16;1H",27,"[1;31mGAME OVER",27,"[0;37m   R = jogar de novo, Q = sair",27,"[0m",27,"[K",0
s_quit:   db 27,"[0m",27,"[?25h",27,"[17;1HAte a proxima!",13,10,0

map_rom:
        db "#####################",0,0,0,0,0,0,0,0,0,0,0
        db "#......*..#.........#",0,0,0,0,0,0,0,0,0,0,0
        db "#.###.###.#.###.###.#",0,0,0,0,0,0,0,0,0,0,0
        db "#...................#",0,0,0,0,0,0,0,0,0,0,0
        db "#.###.#.#####.#.###.#",0,0,0,0,0,0,0,0,0,0,0
        db "#*....#. ... .#....*#",0,0,0,0,0,0,0,0,0,0,0
        db "#.###.#.#####.#.###.#",0,0,0,0,0,0,0,0,0,0,0
        db "#...................#",0,0,0,0,0,0,0,0,0,0,0
        db "#.###.###.#.###.###.#",0,0,0,0,0,0,0,0,0,0,0
        db "#......... ..*......#",0,0,0,0,0,0,0,0,0,0,0
        db "#####################",0,0,0,0,0,0,0,0,0,0,0

