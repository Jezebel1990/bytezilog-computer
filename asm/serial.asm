
; ============================================================
; BYTEZILOG - COMUNICACAO SERIAL
; Processador: Zilog Z80
; Periferico: Motorola MC68B50P (ACIA)
; Montador: Pasmo
;
; Clock Z80:       4 MHz
; Clock ACIA E:    2 MHz
; RX CLK / TX CLK: 9615.38 Hz
;
; Interface:
;   Terminal serial do computador
;   Comunicacao assincrona
;
; Rotinas publicas:
;   serial_init
;   serial_send
;   serial_receive
;   serial_try_receive
;
; ATENCAO:
; Os enderecos abaixo sao provisórios.
; Confirmar a decodificacao de E/S antes de executar.
; ============================================================

; ------------------------------------------------------------
; ENDERECOS DA ACIA
; ------------------------------------------------------------

ACIA_DATA    equ 00h
ACIA_STATUS  equ 01h
ACIA_CONTROL equ 01h

; ------------------------------------------------------------
; BITS DO REGISTRADOR DE STATUS
; ------------------------------------------------------------

ACIA_RDRF equ 01h       ; Dado recebido
ACIA_TDRE equ 02h       ; Transmissor disponivel
ACIA_OVRN equ 20h       ; Erro de overrun
ACIA_FE   equ 10h       ; Erro de enquadramento
ACIA_PE   equ 08h       ; Erro de paridade

; ------------------------------------------------------------
; CONFIGURACAO
; ------------------------------------------------------------

; MC68B50P:
; Controle = 00010101b
;
; Divisor de clock = 16
; Formato = 8 bits, sem paridade, 2 stop bits
; Transmissao e recepcao habilitadas
;
; IMPORTANTE:
; A configuracao depende da frequencia efetiva dos clocks
; RX/TX e da tabela de divisores do MC68B50P.

ACIA_CONFIG equ 15h

; ============================================================
; INICIALIZACAO DA ACIA
; ============================================================

serial_init:

        ; Reset mestre da ACIA
        ld a,03h
        out (ACIA_CONTROL),a

        ; Configuracao de comunicacao
        ld a,ACIA_CONFIG
        out (ACIA_CONTROL),a

        ret

; ============================================================
; TRANSMITIR UM CARACTERE
;
; Entrada:
;   A = caractere
;
; Preserva:
;   BC, DE, HL
; ============================================================

serial_send:

        push bc
        push de
        push hl

        ld c,a

serial_send_wait:

        in a,(ACIA_STATUS)
        and ACIA_TDRE
        jr z,serial_send_wait

        ld a,c
        out (ACIA_DATA),a

        pop hl
        pop de
        pop bc

        ret

; ============================================================
; RECEBER UM CARACTERE - BLOQUEANTE
;
; Saida:
;   A = caractere recebido
;
; Preserva:
;   BC, DE, HL
; ============================================================

serial_receive:

        push bc
        push de
        push hl

serial_receive_wait:

        in a,(ACIA_STATUS)
        and ACIA_RDRF
        jr z,serial_receive_wait

        in a,(ACIA_DATA)

        ld c,a

        ld a,c

        pop hl
        pop de
        pop bc

        ret

; ============================================================
; VERIFICAR RECEPCAO - NAO BLOQUEANTE
;
; Saida:
;   A = caractere recebido
;   CY = 1 se recebeu
;   CY = 0 se nao recebeu
;
; Preserva:
;   BC, DE, HL
; ============================================================

serial_try_receive:

        push bc
        push de
        push hl

        in a,(ACIA_STATUS)
        and ACIA_RDRF
        jr z,serial_try_empty

        in a,(ACIA_DATA)

        ld c,a

        pop hl
        pop de
        push de
        push hl

        ld a,c

        pop hl
        pop de
        pop bc

        scf
        ret

serial_try_empty:

        pop hl
        pop de
        pop bc

        or a
        ret

; ============================================================
; FIM DO MODULO SERIAL
; ============================================================
