#include "wokwi-api.h"
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#define MEM_SIZE 32768

typedef struct {
  pin_t addr[15];
  pin_t data[8];
  pin_t cs;
  pin_t oe;
  pin_t we;
  pin_t vcc;
  pin_t gnd;
  uint8_t memory[MEM_SIZE];
} chip_state_t;

static uint16_t read_address_bus(chip_state_t *chip) {
  uint16_t a = 0;
  for (int i = 0; i < 15; i++) {
    if (pin_read(chip->addr[i])) {
      a |= (uint16_t)(1u << i);
    }
  }
  return a;
}

static uint8_t read_data_bus(chip_state_t *chip) {
  uint8_t v = 0;
  for (int i = 0; i < 8; i++) {
    if (pin_read(chip->data[i])) {
      v |= (uint8_t)(1u << i);
    }
  }
  return v;
}

static void release_data_bus(chip_state_t *chip) {
  for (int i = 0; i < 8; i++) {
    pin_mode(chip->data[i], INPUT);
  }
}

static void drive_data_bus(chip_state_t *chip, uint8_t value) {
  for (int i = 0; i < 8; i++) {
    pin_mode(chip->data[i], OUTPUT);
    pin_write(chip->data[i], (value >> i) & 1);
  }
}

static void update_bus(chip_state_t *chip) {
  uint16_t addr = read_address_bus(chip);
  bool cs_on = (pin_read(chip->cs) == LOW);
  bool oe_on = (pin_read(chip->oe) == LOW);
  bool we_on = (pin_read(chip->we) == LOW);

  if (cs_on && we_on && !oe_on) {
    uint8_t d = read_data_bus(chip);
    chip->memory[addr] = d;
    release_data_bus(chip);
  } else if (cs_on && oe_on && !we_on) {
    drive_data_bus(chip, chip->memory[addr]);
  } else {
    release_data_bus(chip);
  }
}

static void on_pin_change(void *user_data, pin_t pin, uint32_t value) {
  chip_state_t *chip = (chip_state_t *)user_data;
  update_bus(chip);
}

void chip_init(void) {
  chip_state_t *chip = malloc(sizeof(chip_state_t));
  memset(chip->memory, 0, MEM_SIZE);

  char pin_name[8];

  for (int i = 0; i < 15; i++) {
    sprintf(pin_name, "A%d", i);
    chip->addr[i] = pin_init(pin_name, INPUT);
    const pin_watch_config_t wc = { .edge = BOTH, .pin_change = on_pin_change, .user_data = chip };
    pin_watch(chip->addr[i], &wc);
  }

  for (int i = 0; i < 8; i++) {
    sprintf(pin_name, "D%d", i);
    chip->data[i] = pin_init(pin_name, INPUT);
    const pin_watch_config_t wc = { .edge = BOTH, .pin_change = on_pin_change, .user_data = chip };
    pin_watch(chip->data[i], &wc);
  }

  chip->cs  = pin_init("CS",  INPUT_PULLUP);
  chip->oe  = pin_init("OE",  INPUT_PULLUP);
  chip->we  = pin_init("WE",  INPUT_PULLUP);
  chip->vcc = pin_init("VCC", INPUT);
  chip->gnd = pin_init("GND", INPUT);

  const pin_watch_config_t wc = { .edge = BOTH, .pin_change = on_pin_change, .user_data = chip };
  pin_watch(chip->cs, &wc);
  pin_watch(chip->oe, &wc);
  pin_watch(chip->we, &wc);
}