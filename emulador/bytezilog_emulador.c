#define _POSIX_C_SOURCE 200809L
#include <z80ex/z80ex.h>
#include <stdio.h>
#include <stdlib.h>
#include <stdint.h>
#include <unistd.h>
#include <fcntl.h>
#include <time.h>

static uint8_t mem[65536];
static uint8_t input_queue[4096];
static unsigned q_head = 0, q_tail = 0;

static int queue_empty(void) { return q_head == q_tail; }
static int queue_full(void) { return ((q_tail + 1) % sizeof(input_queue)) == q_head; }
static void queue_push(uint8_t c) {
    if (!queue_full()) {
        input_queue[q_tail] = c;
        q_tail = (q_tail + 1) % sizeof(input_queue);
    }
}
static uint8_t queue_pop(void) {
    uint8_t c = 0;
    if (!queue_empty()) {
        c = input_queue[q_head];
        q_head = (q_head + 1) % sizeof(input_queue);
    }
    return c;
}

static Z80EX_BYTE mem_read(Z80EX_CONTEXT *cpu, Z80EX_WORD addr, int m1, void *ud) {
    (void)cpu; (void)m1; (void)ud;
    return mem[addr];
}
static void mem_write(Z80EX_CONTEXT *cpu, Z80EX_WORD addr, Z80EX_BYTE value, void *ud) {
    (void)cpu; (void)ud;
    if (addr >= 0x8000) mem[addr] = value;
}
static Z80EX_BYTE port_read(Z80EX_CONTEXT *cpu, Z80EX_WORD port, void *ud) {
    (void)cpu; (void)ud;
    switch (port & 0xff) {
        case 0x01: return (uint8_t)(0x02 | (queue_empty() ? 0x00 : 0x01));
        case 0x00: return queue_pop();
        default: return 0xff;
    }
}
static void port_write(Z80EX_CONTEXT *cpu, Z80EX_WORD port, Z80EX_BYTE value, void *ud) {
    (void)cpu; (void)ud;
    if ((port & 0xff) == 0x00) (void)write(STDOUT_FILENO, &value, 1);
}
static void pace_cycles(uint64_t cycles, struct timespec *deadline) {
    uint64_t ns = (cycles * 1000000000ULL) / 4000000ULL;
    deadline->tv_nsec += (long)ns;
    while (deadline->tv_nsec >= 1000000000L) {
        deadline->tv_sec++;
        deadline->tv_nsec -= 1000000000L;
    }
    clock_nanosleep(CLOCK_MONOTONIC, TIMER_ABSTIME, deadline, NULL);
}

int main(int argc, char **argv) {
    if (argc != 2) {
        fprintf(stderr, "Uso: %s caminho/bytezilog_final_eeprom.bin\n", argv[0]);
        return 2;
    }
    FILE *f = fopen(argv[1], "rb");
    if (!f) { perror("Não foi possível abrir a imagem EEPROM"); return 1; }
    size_t n = fread(mem, 1, 0x8000, f);
    int extra = fgetc(f);
    fclose(f);
    if (n != 0x8000 || extra != EOF) {
        fprintf(stderr, "Imagem inválida: esperado exatamente 32768 bytes; lidos %zu.\n", n);
        return 1;
    }

    int flags = fcntl(STDIN_FILENO, F_GETFL, 0);
    if (flags >= 0) (void)fcntl(STDIN_FILENO, F_SETFL, flags | O_NONBLOCK);
    setvbuf(stdout, NULL, _IONBF, 0);

    Z80EX_CONTEXT *cpu = z80ex_create(
        mem_read, NULL, mem_write, NULL,
        port_read, NULL, port_write, NULL, NULL, NULL
    );
    if (!cpu) { fprintf(stderr, "Falha ao criar CPU Z80.\n"); return 1; }

    struct timespec deadline;
    clock_gettime(CLOCK_MONOTONIC, &deadline);

    for (;;) {
        uint8_t buf[256];
        ssize_t got;
        while ((got = read(STDIN_FILENO, buf, sizeof(buf))) > 0) {
            for (ssize_t i = 0; i < got; ++i) queue_push(buf[i]);
        }

        uint64_t cycles = 0;
        while (cycles < 40000) { /* lote de 10 ms a 4 MHz */
            int tstates = z80ex_step(cpu);
            cycles += (uint64_t)(tstates > 0 ? tstates : 4);
        }
        pace_cycles(cycles, &deadline);
    }

    z80ex_destroy(cpu);
    return 0;
}
