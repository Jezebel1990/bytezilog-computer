
        include "asm/memory.asm"

        org ROM_START

reset:
        jp start

start:
        di
        ld sp, STACK_TOP

        xor a
        ld b,a
        ld c,a
        ld d,a
        ld e,a
        ld h,a
        ld l,a

        call serial_init
        jp monitor_start

        include "asm/serial.asm"
        include "asm/monitor.asm"
        include "asm/pacman.asm"
