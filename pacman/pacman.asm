; ============================================================
;  PAC-MAN para o chip Z80 do Wokwi (saida via UART / terminal ANSI)
; ============================================================
; Regras:
;   "C" (jogador) move com WASD ou com as SETAS
;   "M" (fantasmas) perseguem "C" (perseguicao gulosa)
;   Se o JOGADOR mover para cima do "M" -> come o M, score += 100
;   Se o M mover para cima do jogador DE FRENTE (o jogador vinha na direcao
;   dele) -> o jogador come o M (+100). Antes isso era uma "loteria": o jogador
;   anda 1 casa por tick e o M 1 casa a cada 2 ticks, entao em ~1/3 dos
;   confrontos frontais o M pisava primeiro e o jogador perdia a vida.
;   Se o M alcanca o jogador PARADO, DE LADO ou POR TRAS -> perde 1 vida
;   Pontinhos "." valem +10 cada
;   Comer TODOS os pontinhos e TODOS os M -> proximo nivel (mapa novo e
;   +3 M a cada nivel: nivel 1 = 3 M, nivel 2 = 6 M, nivel 3 = 9 M...;
;   pontuacao e vidas continuam). O mapa so tem 99 casas de nascimento
;   validas, entao o maximo e 99 M (nivel 33 em diante).
;   O jogo nao tem vencedor: so acaba
;   com GAME OVER quando as 3 vidas se esgotam.
;   R = reiniciar, Q = sair.
;
; I/O do chip:
;   porta 0 = status (bit0 = RX pronto, bit1 = TX livre)
;   porta 1 = dado (leitura = tecla recebida, escrita = envia pela UART)
;   porta 2 = tick do jogo (1 se passou um intervalo; limpa ao ler)
;
; Usa so instrucoes que o emulador do chip.c implementa (sem IX/IY).

        org 0x0000

; ---------------- constantes ----------------
MAP         equ 0x9000          ; mapa em RAM: 11 linhas x 32 bytes (21 usados)
VARS        equ 0x9200
START_G     equ 3               ; fantasmas no nivel 1
ADD_G       equ 3               ; fantasmas acrescentados a cada novo nivel
MAXG        equ 99              ; maximo (= casas de nascimento em gstart)
PAUSE_TICKS equ 8               ; pausa depois de perder uma vida
START_X     equ 10
START_Y     equ 9

; direcoes: 0 = direita, 1 = esquerda, 2 = baixo, 3 = cima, 4 = parado

; ---------------- variaveis ----------------
px          equ VARS+0
py          equ VARS+1
pdir        equ VARS+2
pnext       equ VARS+3
lives       equ VARS+4
score       equ VARS+5          ; 16 bits
gleft       equ VARS+7          ; fantasmas ainda vivos
state       equ VARS+8          ; 0 jogando, 1 game over
pause       equ VARS+9
tickc       equ VARS+10
esc_state   equ VARS+11
hud_dirty   equ VARS+12
cellx       equ VARS+13
celly       equ VARS+14
oldx        equ VARS+15
oldy        equ VARS+16
gm_rec      equ VARS+18         ; 16 bits
gm_x        equ VARS+20
gm_y        equ VARS+21
gm_dir      equ VARS+22
best_dist   equ VARS+23
best_dir    equ VARS+24
cand        equ VARS+25
gi          equ VARS+26
dotsleft    equ VARS+27         ; pontinhos que faltam no mapa
level       equ VARS+28         ; nivel atual (1..99)
lvlup       equ VARS+29         ; 1 = pausa de troca de nivel em andamento
msgt        equ VARS+30         ; ticks ate apagar a mensagem "comeu um M"
ng         equ VARS+31          ; numero de fantasmas do nivel atual
gtab       equ VARS+32         ; ng registros de 4 bytes: x, y, dir, vivo (ate MAXG)

; ---------------- programa principal ----------------
start:
        di
        ld sp,0xFFFF
        call init_game
main_loop:
        call read_input
        in a,(2)
        or a
        jr z,main_loop
        call game_tick
        jr main_loop

restart:
        jp start

quit:
        ld hl,s_quit
        call puts
        halt

; ---------------- inicializacao ----------------
init_game:
        ld hl,map_rom
        ld de,MAP
        ld bc,352
        ldir
        call count_dots
        ld a,1
        ld (level),a
        xor a
        ld (lvlup),a
        ld (state),a
        ld (pause),a
        ld (tickc),a
        ld (esc_state),a
        ld (hud_dirty),a
        ld (msgt),a
        ld hl,0
        ld (score),hl
        ld a,3
        ld (lives),a
        ld a,START_G
        ld (ng),a
        ld (gleft),a
        call copy_ghosts
        call place_player
        ld hl,s_init
        call puts
        call draw_map
        call draw_hud
        ret

place_player:
        ld a,START_X
        ld (px),a
        ld a,START_Y
        ld (py),a
        ld a,4
        ld (pdir),a
        ld (pnext),a
        ret

; copia os ng primeiros registros de gstart para gtab (todos vivos)
copy_ghosts:
        ld a,(ng)
        ld l,a
        ld h,0
        add hl,hl
        add hl,hl                   ; HL = ng*4
        ld b,h
        ld c,l
        ld hl,gstart
        ld de,gtab
        ldir
        ret

; volta os fantasmas vivos para a posicao inicial (x, y, dir)
reset_ghosts:
        ld hl,gstart
        ld de,gtab
        ld a,(ng)
        ld b,a
rg_loop:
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
        djnz rg_loop
        ret

; ---------------- entrada (teclado via UART) ----------------
; Decodificador de teclas. Aceita:
;   W A S D (maiuscula ou minuscula), R = reiniciar, Q = sair
;   SETAS em qualquer formato ANSI/VT100:
;       ESC [ A      (modo normal)
;       ESC O A      (modo "application cursor keys")
;       ESC [ 1 ; 5 A (com modificadores: Ctrl/Shift/Alt + seta)
; Os bytes podem chegar fragmentados (um por vez, em ticks diferentes): o estado
; do decodificador fica em esc_state:
;   0 = normal   1 = recebeu ESC   2 = dentro de ESC [ ... / ESC O ... (espera o
;   byte final A/B/C/D; parametros como "1;5" sao ignorados)
read_input:
        in a,(0)
        and 1
        ret z                       ; nada na fila
        in a,(1)
        ld b,a                      ; B = byte recebido
        ld a,(esc_state)
        or a
        jr z,ri_norm
        cp 1
        jr z,ri_esc1
        ; ---- estado 2: pula parametros (0x20-0x3F) ate o byte final (0x40-0x7E)
        ld a,b
        cp 27
        jr z,ri_getesc              ; novo ESC no meio: recomeca a sequencia
        cp 32
        jr c,ri_abort               ; caractere de controle: aborta a sequencia
        cp 64
        jr c,read_input             ; parametro ('1', ';', '5'...): continua no estado 2
        xor a
        ld (esc_state),a            ; byte final: a sequencia acabou
        ld a,b
        ld e,3
        cp 65                       ; 'A' = seta cima
        jr z,ri_set
        ld e,2
        cp 66                       ; 'B' = seta baixo
        jr z,ri_set
        ld e,0
        cp 67                       ; 'C' = seta direita
        jr z,ri_set
        ld e,1
        cp 68                       ; 'D' = seta esquerda
        jr z,ri_set
        jp read_input               ; outra tecla especial (Home, End, F1...): ignora
ri_esc1:
        ld a,b
        cp 91                       ; '[' (modo normal)
        jr z,ri_csi
        cp 79                       ; 'O' (modo "application cursor keys")
        jr z,ri_csi
        xor a                       ; ESC + outra coisa: trata como tecla normal
        ld (esc_state),a
ri_norm:
        ld a,b
        cp 27
        jr nz,ri_nesc
ri_getesc:
        ld a,1
        ld (esc_state),a
        jp read_input
ri_csi:
        ld a,2
        ld (esc_state),a
        jp read_input
ri_abort:
        xor a
        ld (esc_state),a
        jp read_input
ri_nesc:
        or 0x20                     ; minuscula
        ld e,0
        cp 100                      ; 'd'
        jr z,ri_set
        ld e,1
        cp 97                       ; 'a'
        jr z,ri_set
        ld e,2
        cp 115                      ; 's'
        jr z,ri_set
        ld e,3
        cp 119                      ; 'w'
        jr z,ri_set
        cp 113                      ; 'q'
        jp z,quit
        cp 114                      ; 'r'
        jp z,restart
        jp read_input
ri_set:
        ld a,e
        ld (pnext),a
        jp read_input

; ---------------- um tick do jogo ----------------
game_tick:
        ld a,(state)
        or a
        ret nz                      ; fim de jogo: so R / Q
        ld a,(pause)
        or a
        jr z,gtk_run
        dec a
        ld (pause),a
        ret nz
        ld a,(lvlup)
        or a
        jp nz,new_level             ; fim da pausa de nivel completo
        jp respawn                  ; fim da pausa de vida perdida
gtk_run:
        call player_tick            ; 1) jogador anda (come pontinho / M)
        ld a,(pause)
        or a
        jr nz,gtk_end               ; completou o nivel neste tick
        ld a,(tickc)
        xor 1
        ld (tickc),a
        call nz,ghosts_tick         ; 2) fantasmas andam (1 passo a cada 2 ticks)
gtk_end:
        ld a,(msgt)
        or a
        jr z,gtk_hud
        dec a
        ld (msgt),a
        jr nz,gtk_hud
        ld hl,s_clear               ; acabou o tempo: apaga a mensagem
        call puts
gtk_hud:
        ld a,(hud_dirty)
        or a
        jr z,gtk_msg
        xor a
        ld (hud_dirty),a
        call draw_hud
gtk_msg:
        ld a,(state)
        cp 1
        ret nz
        ld hl,s_over
        jp puts

; fim da pausa de nivel completo: mapa novo e +ADD_G fantasmas
; (score e vidas ficam)
new_level:
        xor a
        ld (lvlup),a
        ld hl,map_rom
        ld de,MAP
        ld bc,352
        ldir
        ld a,(ng)
        add a,ADD_G                 ; +3 fantasmas neste nivel
        cp MAXG+1
        jr c,nl_ok
        ld a,MAXG                   ; limite: casas de nascimento do mapa
nl_ok:
        ld (ng),a
        ld (gleft),a
        call copy_ghosts            ; posicoes de gstart, todos com "vivo" = 1
        call count_dots
        call place_player
        ld hl,s_clear
        call puts
        call draw_hud               ; mostra o novo total de fantasmas
        jp draw_map

; conta os pontinhos '.' do mapa em RAM -> dotsleft
count_dots:
        ld hl,MAP
        ld bc,352
        ld d,0
cd_l:
        ld a,(hl)
        cp 46
        jr nz,cd_n
        inc d
cd_n:
        inc hl
        dec bc
        ld a,b
        or c
        jr nz,cd_l
        ld a,d
        ld (dotsleft),a
        ret

; sem pontinhos e sem M -> sobe de nivel (pausa curta, depois new_level)
check_level:
        ld a,(dotsleft)
        or a
        ret nz
        ld a,(gleft)
        or a
        ret nz
        ld a,(level)
        cp 99
        jr z,cl_n
        inc a
        ld (level),a
cl_n:
        ld a,1
        ld (lvlup),a
        ld (hud_dirty),a
        ld a,PAUSE_TICKS
        ld (pause),a
        ld hl,s_lvl
        jp puts

; depois de perder uma vida: recoloca todos e redesenha
respawn:
        call place_player
        call reset_ghosts
        ld hl,s_clear
        call puts
        jp draw_map

; ---------------- jogador ----------------
player_tick:
        ld a,(pnext)                ; tenta virar para a direcao pedida
        cp 4
        jr z,pt_cur
        ld a,(px)
        ld b,a
        ld a,(py)
        ld c,a
        ld a,(pnext)
        call apply_dir
        call check_wall
        jr z,pt_cur
        ld a,(pnext)
        ld (pdir),a
pt_cur:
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
        jr nz,pt_move
        ld a,4                      ; bateu na parede: para
        ld (pdir),a
        ret
pt_move:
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
        cp 46                       ; '.'
        jr nz,pt_g
        ld (hl),32
        ld de,10
        call add_score
        ld a,(dotsleft)
        dec a
        ld (dotsleft),a
pt_g:
        call eat_ghost              ; jogador pisou num M? -> come
        call check_level            ; acabaram pontinhos e M? -> proximo nivel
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

; se algum M vivo esta na celula do jogador: come (+100)
eat_ghost:
        ld hl,gtab
        ld a,(ng)
        ld b,a
eg_loop:
        push hl
        ld a,(px)
        cp (hl)
        jr nz,eg_next
        inc hl
        ld a,(py)
        cp (hl)
        jr nz,eg_next
        inc hl
        inc hl
        ld a,(hl)                   ; HL -> byte "vivo"
        or a
        jr z,eg_next
        call kill_ghost             ; preserva B (contador do loop)
eg_next:
        pop hl
        inc hl
        inc hl
        inc hl
        inc hl
        djnz eg_loop
        ret

; HL = endereco do byte "vivo" de um M que o jogador acabou de comer:
; marca como morto, +100, um M a menos, mostra a mensagem por alguns ticks.
; Nao altera B nem C.
kill_ghost:
        ld (hl),0                   ; morto
        ld de,100
        call add_score
        ld a,(gleft)
        dec a
        ld (gleft),a
        ld a,10
        ld (msgt),a                 ; a mensagem some depois de 10 ticks
        ld hl,s_eat
        jp puts

; score += DE
add_score:
        push hl
        ld hl,(score)
        add hl,de
        ld (score),hl
        ld a,1
        ld (hud_dirty),a
        pop hl
        ret

; ---------------- fantasmas ----------------
ghosts_tick:
        xor a
        ld (gi),a
gt_loop:
        ld a,(gi)
        ld hl,ng
        cp (hl)
        ret nc
        call ghost_addr
        inc hl
        inc hl
        inc hl
        ld a,(hl)                   ; vivo?
        or a
        jr z,gt_next
        ld a,(gi)
        call ghost_move
        ld a,(state)
        or a
        ret nz                      ; game over
        ld a,(pause)
        or a
        ret nz                      ; jogador foi pego
gt_next:
        ld a,(gi)
        inc a
        ld (gi),a
        jr gt_loop

; A = indice -> HL = endereco do registro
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

; move o fantasma A um passo, perseguindo o jogador (guloso: escolhe a
; direcao livre que deixa a distancia de Manhattan menor; so volta para
; tras se nao houver outra saida)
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
        ld a,255
        ld (best_dist),a
        ld (best_dir),a
        xor a
        ld (cand),a
gm_try:
        ld a,(gm_dir)
        xor 1
        ld b,a
        ld a,(cand)
        cp b
        jr z,gm_next                ; nao volta para tras
        ld a,(gm_x)
        ld b,a
        ld a,(gm_y)
        ld c,a
        ld a,(cand)
        call apply_dir
        call check_wall
        jr z,gm_next                ; parede
        ld a,(px)                   ; d = |px-x| + |py-y|
        sub b
        jr nc,gm_ax
        neg
gm_ax:
        ld d,a
        ld a,(py)
        sub c
        jr nc,gm_ay
        neg
gm_ay:
        add a,d
        ld d,a
        ld a,(best_dist)
        cp d
        jr c,gm_next                ; best < d
        jr z,gm_next                ; best == d (fica com a primeira)
        ld a,d
        ld (best_dist),a
        ld a,(cand)
        ld (best_dir),a
gm_next:
        ld a,(cand)
        inc a
        ld (cand),a
        cp 4
        jr nz,gm_try
        ld a,(best_dir)
        cp 255
        jr nz,gm_go
        ld a,(gm_dir)               ; sem saida: tenta voltar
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
gm_go:
        ld a,(gm_x)
        ld b,a
        ld a,(gm_y)
        ld c,a
        ld a,(best_dir)
        call apply_dir              ; B,C = nova posicao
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
        call draw_cell              ; apaga a posicao antiga
        pop bc
        call draw_cell              ; desenha a nova
        ld a,(px)                   ; M pisou no jogador?
        cp b
        ret nz
        ld a,(py)
        cp c
        ret nz
        ; contato. Se o jogador vinha DE FRENTE (direcao oposta a do M), ele
        ; atacou primeiro: o jogador come o M. Caso contrario (parado, de lado
        ; ou fugindo) o M pegou o jogador.
        ld a,(best_dir)
        xor 1                       ; direcao oposta ao movimento do M
        ld hl,pdir
        cp (hl)
        jp nz,player_hit
        ld hl,(gm_rec)
        inc hl
        inc hl
        inc hl                      ; HL -> byte "vivo" deste M
        call kill_ghost
        call check_level            ; era o ultimo M/pontinho? -> proximo nivel
        jp draw_cell                ; redesenha a celula: agora mostra o "C"

; jogador perdeu 1 vida
player_hit:
        ld a,(lives)
        dec a
        ld (lives),a
        ld a,1
        ld (hud_dirty),a
        ld a,(lives)
        or a
        jr nz,ph_life
        ld a,1                      ; 0 vidas: game over
        ld (state),a
        ret
ph_life:
        ld a,PAUSE_TICKS
        ld (pause),a
        ld hl,s_hit
        jp puts

; ---------------- utilitarios de mapa ----------------
; B = x, C = y  ->  HL = endereco da celula no mapa (preserva B, C, DE)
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

; B = x, C = y -> Z = parede
check_wall:
        call tile_addr
        ld a,(hl)
        cp 35                       ; '#'
        ret

; A = direcao, B = x, C = y -> B, C = nova posicao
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

; ---------------- desenho ----------------
; desenha o mapa inteiro (linha por linha)
draw_map:
        xor a
        ld (celly),a
dm_row:
        ld a,(celly)
        add a,4
        ld b,a
        ld c,1
        call goto
        xor a
        ld (cellx),a
dm_col:
        call cell_out
        ld a,(cellx)
        inc a
        ld (cellx),a
        cp 21
        jr nz,dm_col
        ld a,(celly)
        inc a
        ld (celly),a
        cp 11
        jr nz,dm_row
        ret

; B = x, C = y: redesenha uma celula (preserva registradores)
draw_cell:
        push af
        push bc
        push de
        push hl
        ld a,b
        ld (cellx),a
        ld a,c
        ld (celly),a
        add a,4                     ; linha da tela = y + 4
        ld b,a
        ld a,(cellx)
        add a,a                     ; coluna da tela = 2x + 1
        inc a
        ld c,a
        call goto
        call cell_out
        pop hl
        pop de
        pop bc
        pop af
        ret

; escreve a celula (cellx, celly): fantasma > jogador > mapa
cell_out:
        ld hl,gtab
        ld a,(ng)
        ld b,a
        ld c,0
co_g:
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
        jr z,co_gn
        ld a,(cellx)
        cp d
        jr nz,co_gn
        ld a,(celly)
        cp e
        jr nz,co_gn
        ld a,c                      ; cor = gcol[indice mod 3]
co_m3:
        cp 3
        jr c,co_m3d
        sub 3
        jr co_m3
co_m3d:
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
        ld a,77                     ; 'M'
        jp co_print
co_gn:
        inc c
        djnz co_g
        ld a,(px)
        ld hl,cellx
        cp (hl)
        jr nz,co_map
        ld a,(py)
        ld hl,celly
        cp (hl)
        jr nz,co_map
        ld hl,c_pl
        call puts
        ld a,67                     ; 'C'
        jp co_print
co_map:
        ld a,(cellx)
        ld b,a
        ld a,(celly)
        ld c,a
        call tile_addr
        ld a,(hl)
        cp 35                       ; '#'
        jr nz,co_t1
        ld hl,c_wall
        call puts
        ld a,32
        jp co_print
co_t1:
        cp 46                       ; '.'
        jr nz,co_t3
        ld hl,c_dot
        call puts
        ld a,46
        jp co_print
co_t3:
        ld hl,c_reset
        call puts
        ld a,32
co_print:
        call putc
        ld a,32
        jp putc

draw_hud:
        ld hl,s_hud1
        call puts
        ld a,(level)
        call put_dec8
        ld hl,s_hud1b
        call puts
        ld hl,(score)
        call print5
        ld hl,s_hud2
        call puts
        ld a,(lives)
        add a,48
        call putc
        ld hl,s_hud3
        call puts
        ld a,(gleft)
        call put_dec8               ; ate 2 digitos (0..99)
        ld hl,s_hud4
        jp puts

; HL (0..65535) em 5 digitos
print5:
        ld de,10000
        call pdig
        ld de,1000
        call pdig
        ld de,100
        call pdig
        ld de,10
        call pdig
        ld a,l
        add a,48
        jp putc
pdig:
        ld b,48
pdig_l:
        ld a,l
        sub e
        ld c,a
        ld a,h
        sbc a,d
        jr c,pdig_d
        ld h,a
        ld l,c
        inc b
        jr pdig_l
pdig_d:
        ld a,b
        jp putc

; ---------------- terminal ----------------
; ESC [ B ; C H   (B = linha, C = coluna, base 1)
goto:
        ld a,27
        call putc
        ld a,91
        call putc
        ld a,b
        call put_dec8
        ld a,59
        call putc
        ld a,c
        call put_dec8
        ld a,72
        jp putc

; A (0..99) em decimal, sem zero a esquerda
put_dec8:
        push de
        ld d,48
pd8_l:
        cp 10
        jr c,pd8_d
        sub 10
        inc d
        jr pd8_l
pd8_d:
        push af
        ld a,d
        cp 48
        jr z,pd8_u
        call putc
pd8_u:
        pop af
        add a,48
        call putc
        pop de
        ret

putc:
        push af
pc_w:
        in a,(0)
        and 2
        jr z,pc_w
        pop af
        out (1),a
        ret

puts:
        ld a,(hl)
        or a
        ret z
        call putc
        inc hl
        jr puts

; ---------------- dados ----------------
dxtab:  db 1,255,0,0
dytab:  db 0,0,1,255

; casas de nascimento dos fantasmas: x, y, dir (4 = parado), vivo
; O nivel N usa as primeiras 3*N entradas. As 3 primeiras sao as do nivel 1;
; as demais sao casas livres a >= 5 passos do jogador, das mais longe para
; as mais perto, todas diferentes (sem fantasmas empilhados).
gstart: db 8,5,4,1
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

c_wall:  db 27,"[0;44m",0
c_reset: db 27,"[0m",0
c_dot:   db 27,"[0;37m",0
c_pl:    db 27,"[1;33m",0
c_g0:    db 27,"[1;31m",0
c_g1:    db 27,"[1;35m",0
c_g2:    db 27,"[1;36m",0

s_init:  db 27,"[0m",27,"[2J",27,"[H",27,"[?25l",27,"[?1l"
         db 27,"[2;1H",27,"[0;36m","W/A/S/D ou setas: mover   R: reiniciar   Q: sair",27,"[0m"
         db 27,"[3;1H",27,"[0;37m","C = voce   M = fantasma (avance sobre ele para comer: +100)",27,"[0m",0
s_hud1:  db 27,"[1;1H",27,"[1;33mPAC-MAN",27,"[0;37m   NIVEL ",27,"[1;37m",0
s_hud1b: db 27,"[0;37m   PONTOS ",27,"[1;37m",0
s_hud2:  db 27,"[0;37m   VIDAS ",27,"[1;33m",0
s_hud3:  db 27,"[0;37m   FANTASMAS ",27,"[1;31m",0
s_hud4:  db 27,"[0m",27,"[K",0
s_eat:   db 27,"[16;1H",27,"[1;32mVoce comeu um M! +100",27,"[0m",27,"[K",0
s_hit:   db 27,"[16;1H",27,"[1;31mO fantasma te pegou!",27,"[0m",27,"[K",0
s_clear: db 27,"[16;1H",27,"[0m",27,"[K",0
s_lvl:   db 27,"[16;1H",27,"[1;32mNIVEL COMPLETO! Proximo nivel com 3 novos M...",27,"[0m",27,"[K",0
s_over:  db 27,"[16;1H",27,"[1;31mGAME OVER",27,"[0;37m   R = jogar de novo, Q = sair",27,"[0m",27,"[K",0
s_quit:  db 27,"[0m",27,"[?25h",27,"[17;1H","Ate a proxima!",13,10,0

; mapa 21x11 (cada linha ocupa 32 bytes na RAM)
map_rom:
        db "#####################",0,0,0,0,0,0,0,0,0,0,0
        db "#.........#.........#",0,0,0,0,0,0,0,0,0,0,0
        db "#.###.###.#.###.###.#",0,0,0,0,0,0,0,0,0,0,0
        db "#...................#",0,0,0,0,0,0,0,0,0,0,0
        db "#.###.#.#####.#.###.#",0,0,0,0,0,0,0,0,0,0,0
        db "#.....#. ... .#.....#",0,0,0,0,0,0,0,0,0,0,0
        db "#.###.#.#####.#.###.#",0,0,0,0,0,0,0,0,0,0,0
        db "#...................#",0,0,0,0,0,0,0,0,0,0,0
        db "#.###.###.#.###.###.#",0,0,0,0,0,0,0,0,0,0,0
        db "#......... .........#",0,0,0,0,0,0,0,0,0,0,0
        db "#####################",0,0,0,0,0,0,0,0,0,0,0
