
#include "wokwi-api.h"
#include <stdio.h>
#include <stdlib.h>
#include <stdbool.h>
#include <stdint.h>

typedef struct {
  pin_t data[8];       // D0 a D7
  pin_t cs;            // Chip Select - LOW ativo
  pin_t rs;            // Register Select
  pin_t rd;            // Read - LOW ativo
  pin_t wr;            // Write - LOW ativo

  uart_dev_t uart;

  uint8_t rx_byte;
  bool rx_ready;
  bool bus_driving;

} chip_state_t;


// Coloca o barramento de dados em entrada ou saída
static void set_data_bus_mode(chip_state_t *chip, uint32_t mode) {

  for (int i = 0; i < 8; i++) {
    pin_mode(chip->data[i], mode);
  }

  chip->bus_driving = (mode == OUTPUT);
}


// Escreve um byte no barramento
static void write_data_bus(chip_state_t *chip, uint8_t value) {

  if (!chip->bus_driving) {
    set_data_bus_mode(chip, OUTPUT);
  }

  for (int i = 0; i < 8; i++) {
    pin_write(chip->data[i], (value >> i) & 1);
  }
}


// Lê um byte do barramento
static uint8_t read_data_bus(chip_state_t *chip) {

  uint8_t value = 0;

  for (int i = 0; i < 8; i++) {

    if (pin_read(chip->data[i])) {
      value |= (1 << i);
    }
  }

  return value;
}


// Recebe dados pela UART
static void on_uart_rx_data(void *user_data, uint8_t byte) {

  chip_state_t *chip = (chip_state_t *)user_data;

  chip->rx_byte = byte;
  chip->rx_ready = true;

  printf("UART RX: 0x%02X\n", byte);
}


// Monitora os sinais de controle da UART
static void update_uart_bus(
  void *user_data,
  pin_t pin,
  uint32_t value
) {

  chip_state_t *chip = (chip_state_t *)user_data;

  bool cs_active = (pin_read(chip->cs) == LOW);
  bool rd_active = (pin_read(chip->rd) == LOW);
  bool wr_active = (pin_read(chip->wr) == LOW);
  bool rs_high = (pin_read(chip->rs) == HIGH);


  // Chip não selecionado: libera o barramento
  if (!cs_active) {

    if (chip->bus_driving) {
      set_data_bus_mode(chip, INPUT);
    }

    return;
  }


  // --------------------------------
  // ESCRITA: Z80 -> UART
  // --------------------------------

  // Processa somente na descida de WR
  if (pin == chip->wr && value == LOW && wr_active) {

    if (chip->bus_driving) {
      set_data_bus_mode(chip, INPUT);
    }

    uint8_t d = read_data_bus(chip);

    if (rs_high) {

      printf(
        "UART TX: 0x%02X - %c\n",
        d,
        (d >= 32 && d <= 126) ? d : '.'
      );

      uart_write(chip->uart, &d, 1);

    } else {

      // Master Reset
      if ((d & 0x03) == 0x03) {

        chip->rx_ready = false;

        printf("UART: MASTER RESET\n");
      }
    }

    return;
  }


  // --------------------------------
  // LEITURA: UART -> Z80
  // --------------------------------

  // Processa somente na descida de RD
  if (pin == chip->rd && value == LOW && rd_active) {

    if (rs_high) {

      // RS=1: registro de dados
      uint8_t received = chip->rx_ready
        ? chip->rx_byte
        : 0;

      write_data_bus(chip, received);

      chip->rx_ready = false;

      printf("UART: DADO ENVIADO AO Z80: 0x%02X\n", received);

    } else {

      // RS=0: registro de status
      uint8_t status = 0x02;

      if (chip->rx_ready) {
        status |= 0x01;
      }

      write_data_bus(chip, status);

      printf("UART: STATUS: 0x%02X\n", status);
    }

    return;
  }


  // --------------------------------
  // LIBERAÇÃO DO BARRAMENTO
  // --------------------------------

  if (
    (pin == chip->cs && value == HIGH) ||
    (pin == chip->rd && value == HIGH) ||
    (pin == chip->wr && value == HIGH)
  ) {

    if (chip->bus_driving) {
      set_data_bus_mode(chip, INPUT);
    }
  }
}


// Inicialização do chip
void chip_init(void) {

  chip_state_t *chip = malloc(sizeof(chip_state_t));

  if (chip == NULL) {
    printf("ERRO: FALHA AO ALOCAR MEMORIA DA UART\n");
    return;
  }

  chip->rx_byte = 0;
  chip->rx_ready = false;
  chip->bus_driving = false;


  // Configuração de monitoramento dos pinos
  const pin_watch_config_t watch_cfg = {
    .edge = BOTH,
    .pin_change = update_uart_bus,
    .user_data = chip,
  };


  // Inicialização do barramento D0-D7
  char pin_name[8];

  for (int i = 0; i < 8; i++) {

    sprintf(pin_name, "D%d", i);

    chip->data[i] = pin_init(pin_name, INPUT);

    pin_watch(chip->data[i], &watch_cfg);
  }


  // Inicialização dos sinais de controle
  chip->cs = pin_init("CS", INPUT_PULLUP);
  chip->rs = pin_init("RS", INPUT_PULLDOWN);
  chip->rd = pin_init("RD", INPUT_PULLUP);
  chip->wr = pin_init("WR", INPUT_PULLUP);

  pin_watch(chip->cs, &watch_cfg);
  pin_watch(chip->rs, &watch_cfg);
  pin_watch(chip->rd, &watch_cfg);
  pin_watch(chip->wr, &watch_cfg);


  // Inicialização da comunicação serial
  const uart_config_t uart_config = {

    .tx = pin_init("TX", OUTPUT_HIGH),
    .rx = pin_init("RX", INPUT),

    .baud_rate = 115200,

    .rx_data = on_uart_rx_data,

    .user_data = chip,
  };

  chip->uart = uart_init(&uart_config);


  // Mensagem de inicialização
  setvbuf(stdout, NULL, _IOLBF, 1024);

  printf("====================================\n");
  printf("UART 6850 INICIALIZADA\n");
  printf("BAUD RATE: 115200\n");
  printf("BARRAMENTO: 8 BITS\n");
  printf("====================================\n");
}
