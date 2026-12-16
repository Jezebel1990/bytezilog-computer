; ==================================================
; BYTEZILOG - MAPA DE MEMORIA
; Processador: Zilog Z80
; ==================================================

; EEPROM AT28C256 - 32 KB
ROM_START       equ 0000h
ROM_END         equ 7FFFh
ROM_SIZE        equ 8000h

; SRAM KM62256 - 32 KB
RAM_START       equ 8000h
RAM_END         equ 0FFFFh
RAM_SIZE        equ 8000h

; Pilha do processador
STACK_TOP       equ 0FFFEh
