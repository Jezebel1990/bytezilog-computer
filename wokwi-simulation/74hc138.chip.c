
#include "wokwi-api.h"
#include <stdio.h>
#include <stdlib.h>
#include <stdbool.h>

typedef struct {
  pin_t a0, a1, a2;
  pin_t e1, e2, e3;
  pin_t y[8];
} chip_state_t;

static void update_decoder(
  void *user_data,
  pin_t pin,
  uint32_t value
) {
  chip_state_t *chip = (chip_state_t *)user_data;

  bool e1 = pin_read(chip->e1) == LOW;
  bool e2 = pin_read(chip->e2) == LOW;
  bool e3 = pin_read(chip->e3) == HIGH;

  bool enabled = e1 && e2 && e3;

  if (!enabled) {
    for (int i = 0; i < 8; i++) {
      pin_write(chip->y[i], HIGH);
    }

    printf("DECODER: DESABILITADO E1=%d E2=%d E3=%d\n",
      pin_read(chip->e1),
      pin_read(chip->e2),
      pin_read(chip->e3)
    );

    return;
  }

  uint8_t sel = 0;

  if (pin_read(chip->a0)) sel |= 1;
  if (pin_read(chip->a1)) sel |= 2;
  if (pin_read(chip->a2)) sel |= 4;

  for (int i = 0; i < 8; i++) {
    pin_write(chip->y[i], (i == sel) ? LOW : HIGH);
  }

  printf("DECODER: HABILITADO - Y%d ATIVADO\n", sel);
}

void chip_init(void) {

  setvbuf(stdout, NULL, _IOLBF, 1024);

  printf("DECODER 74HC138 INICIALIZADO\n");

  chip_state_t *chip = malloc(sizeof(chip_state_t));

  if (chip == NULL) {
    printf("ERRO: FALHA NA ALOCACAO DE MEMORIA\n");
    return;
  }

  // Entradas de seleção
  chip->a0 = pin_init("A0", INPUT);
  chip->a1 = pin_init("A1", INPUT);
  chip->a2 = pin_init("A2", INPUT);

  // Entradas de habilitação
  chip->e1 = pin_init("E1", INPUT);
  chip->e2 = pin_init("E2", INPUT);
  chip->e3 = pin_init("E3", INPUT);

  // Saídas ativas em LOW
  char pin_name[8];

  for (int i = 0; i < 8; i++) {
    sprintf(pin_name, "Y%d", i);
    chip->y[i] = pin_init(pin_name, OUTPUT_HIGH);
  }

  // Monitoramento das entradas
  const pin_watch_config_t wc = {
    .edge = BOTH,
    .pin_change = update_decoder,
    .user_data = chip
  };

  pin_watch(chip->a0, &wc);
  pin_watch(chip->a1, &wc);
  pin_watch(chip->a2, &wc);
  pin_watch(chip->e1, &wc);
  pin_watch(chip->e2, &wc);
  pin_watch(chip->e3, &wc);

  // Avalia o estado inicial
  update_decoder(chip, chip->e1, pin_read(chip->e1));

  printf("DECODER: MONITORAMENTO ATIVO\n");
}
