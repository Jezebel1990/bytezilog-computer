# ByteZilog — Computador de 8 bits baseado no Zilog Z80

Simulação de um computador de 8 bits baseado no microprocessador **Zilog Z80**, com firmware próprio, monitor de comandos via comunicação serial e execução de jogos em Assembly.

**Nome da máquina:** ByteZilog  
**Simulador:** [Acessar projeto no Wokwi](https://wokwi.com/projects/480891817388934145)

---

## 1. Sobre o projeto

O **ByteZilog** é um computador de 8 bits desenvolvido e simulado no Wokwi, utilizando como unidade central de processamento o microprocessador Zilog Z80.

O projeto demonstra o funcionamento de um sistema computacional mínimo, desde a inicialização do processador até a execução de programas próprios, explorando conceitos fundamentais de arquitetura e organização de computadores.

A arquitetura contempla memória ROM e RAM, decodificação de endereços, comunicação serial e execução de instruções em Assembly Z80.

O sistema implementa:

- Inicialização do processador a partir de um firmware armazenado em EEPROM.
- Bootloader e monitor de comandos.
- Comunicação serial bidirecional com o computador por meio do Serial Monitor.
- Utilização da memória RAM para armazenamento de dados e programas.
- Execução de aplicações desenvolvidas em Assembly Z80.
- Jogo textual inspirado no clássico Pac-Man.

A simulação utiliza componentes personalizados desenvolvidos em C para representar o funcionamento dos dispositivos de hardware.

## 2. Arquitetura do ByteZilog

O ByteZilog utiliza uma arquitetura de 8 bits, organizada em torno do processador Zilog Z80, com barramento de dados de 8 bits e barramento de endereços de 16 bits.

### 2.1. Componentes principais

| Bloco | Componente | Função |
|---|---|---|
| CPU | Zilog Z80 (DIP-40) | Processamento de instruções e controle do sistema |
| Memória ROM | EEPROM AT28C256 (32 KB) | Armazenamento do firmware, bootloader e monitor |
| Memória RAM | SRAM 62256 (32 KB) | Armazenamento de dados, pilha, variáveis e programas |
| Decodificação | 74HC138 | Seleção dos dispositivos de memória |
| Lógica auxiliar | 74HC00 | Apoio à lógica de decodificação e controle |
| Comunicação serial | UART interna personalizada | Comunicação bidirecional com o terminal |
| Clock | Gerador de clock | Sincronização do processador |
| Interface serial | Arduino Mega 2560 | Ponte de comunicação entre o Z80 e o Serial Monitor |

### 2.2. Mapa de memória

O processador Z80 possui um barramento de endereços de 16 bits, permitindo acessar até 64 KB de memória.

No ByteZilog, esse espaço é dividido igualmente entre memória não volátil e memória volátil.

| Endereço | Memória | Capacidade | Finalidade |
|---|---|---|---|
| `0x0000–0x7FFF` | EEPROM AT28C256 | 32 KB | Firmware, bootloader, monitor e programa residente |
| `0x8000–0xFFFF` | SRAM 62256 | 32 KB | Pilha, variáveis, dados e programas carregados |

A EEPROM ocupa os primeiros 32 KB do espaço de endereçamento, permitindo que o processador encontre as instruções iniciais após a liberação do sinal de reset.

A SRAM ocupa os 32 KB superiores e disponibiliza memória de leitura e escrita para as operações do sistema.

O sinal `MREQ` do Z80 habilita a lógica de seleção de memória. O decodificador 74HC138 utiliza o bit mais significativo do barramento de endereços (`A15`) para selecionar a EEPROM ou a SRAM.

### 2.3. Comunicação e portas de entrada e saída

A comunicação serial permite interagir com o computador por meio do Serial Monitor do Wokwi.

As operações de entrada e saída utilizam as instruções `IN` e `OUT` do Z80, com o sinal `IORQ` participando da seleção dos dispositivos de I/O.

O mapeamento lógico da interface serial é:

| Porta | Operação | Descrição |
|---|---|---|
| `0x00` | `IN` | Leitura do registrador de status da UART |
| `0x01` | `IN` | Leitura do dado recebido |
| `0x01` | `OUT` | Transmissão de um byte pela UART |

Os bits do registrador de status indicam a disponibilidade de dados recebidos e a condição de transmissão.

## 3. Simulação e comunicação serial

### 3.1. Arduino Mega 2560

Na simulação, o Arduino Mega 2560 funciona como uma interface entre a UART implementada no chip Z80 e o Serial Monitor do Wokwi.

Ele não executa a lógica principal do computador nem substitui o processador Z80. Sua função é realizar a comunicação serial e controlar o sinal de reset.

**Ponte serial**

- A UART interna do Z80 simulado disponibiliza os sinais de transmissão (`TX`) e recepção (`RX`).
- Esses sinais são conectados à interface `Serial1` do Arduino Mega.
- O Arduino encaminha os dados entre `Serial1` e `Serial`, permitindo a comunicação bidirecional com o Serial Monitor.
- As mensagens transmitidas pelo Z80 são exibidas no terminal, enquanto os comandos digitados pelo usuário são encaminhados ao processador.

A utilização do Mega 2560 permite manter uma UART dedicada à comunicação com o Z80 e outra destinada à conexão USB com o computador.

**Controle de reset**

O Arduino também controla a inicialização do processador:

- Pino digital 7 do Arduino conectado ao sinal `RESET` do Z80.
- Durante a inicialização, o Arduino mantém o processador em reset por aproximadamente 1 segundo.
- Após esse intervalo, libera o sinal de reset, permitindo que o Z80 comece a executar as instruções a partir do endereço `0x0000`.

**Fluxo de comunicação:**

```text
       Z80 simulado
       UART interna
          TX / RX
             |
             v
      Arduino Mega 2560
          Serial1
             |
       Ponte serial
             |
             v
       Serial (USB)
             |
             v
      Serial Monitor
          do Wokwi
```

### 3.2. Inicialização da memória

Na simulação, não é necessário utilizar um gravador externo de EEPROM.

O conteúdo do programa é disponibilizado diretamente no código do componente AT28C256, por meio do array `pacman_data[]`, carregado durante a inicialização do chip com `memcpy()` em `chip_init`.

Essa abordagem representa uma EEPROM previamente programada, permitindo que o Z80 encontre o firmware assim que o sinal de reset é liberado.

## 4. Firmware e inicialização

O firmware do ByteZilog é responsável por preparar o computador para receber e executar programas.

O fluxo de inicialização é:

```text
        RESET
          |
          v
   Processador Z80
          |
          v
  Execução do firmware
       na EEPROM
          |
          v
      Bootloader
          |
          v
   Inicialização da
    interface serial
          |
          v
    Monitor de comandos
          |
          v
  Recebimento de programa
       pela UART
          |
          v
   Armazenamento na RAM
          |
          v
   Execução do programa
          |
          v
      Jogo em Assembly
```

O monitor de comandos disponibiliza uma interface textual para interação com o computador.

Entre os comandos previstos estão:

| Comando | Função |
|---|---|
| `HELP` | Exibe a lista de comandos disponíveis |
| `READ` | Consulta dados da memória |
| `WRITE` | Escreve dados na memória |
| `EXEC` | Executa um programa carregado na RAM |
| `RESET` | Reinicia o sistema |

## 5. Jogo: ByteZilog Pac-Man

Como demonstração prática da arquitetura, o projeto contempla um jogo textual inspirado no clássico Pac-Man.

Desenvolvido em Assembly Z80, o jogo permite demonstrar a execução de instruções diretamente pelo processador, sem depender de um sistema operacional ou de uma linguagem de alto nível durante sua execução.

A aplicação utiliza os recursos de memória e comunicação serial do computador para apresentar o jogo e receber as interações do usuário.

O jogo representa uma aplicação desenvolvida especificamente para a arquitetura do ByteZilog, demonstrando a integração entre processador, memória, firmware e comunicação serial.

## 6. Tecnologias e ferramentas

| Tecnologia / Ferramenta | Aplicação |
|---|---|
| Zilog Z80 | Microprocessador principal |
| Assembly Z80 | Desenvolvimento do firmware e dos jogos |
| Wokwi | Ambiente de simulação |
| C | Implementação dos componentes personalizados |
| Arduino Mega 2560 | Ponte serial e controle de reset |
| Python | Automação da geração dos arquivos binários |
| Pasmo | Montagem de programas Assembly Z80 |
| Serial Monitor | Comunicação e interação com o computador |

## 7. Como executar a simulação

A simulação do ByteZilog está disponível no Wokwi:

**[Abrir ByteZilog no Wokwi](https://wokwi.com/projects/480891817388934145)**

Para interagir com o computador:

1. Acesse o projeto no Wokwi.
2. Inicie a simulação.
3. Aguarde a inicialização do Z80 e a execução do firmware.
4. Abra o Serial Monitor.
5. Utilize o terminal para visualizar as mensagens e enviar comandos ao sistema.

A comunicação é realizada por meio da ponte serial implementada no Arduino Mega 2560.

## 8. Objetivos educacionais

O ByteZilog busca demonstrar, por meio de uma simulação funcional, conceitos fundamentais de arquitetura e organização de computadores.

Entre os principais conceitos explorados estão:

- Arquitetura de processadores de 8 bits.
- Barramentos de dados, endereços e controle.
- Organização e mapeamento de memória.
- Memórias voláteis e não voláteis.
- Decodificação de endereços.
- Sinais de controle e ciclos de operação do processador.
- Comunicação serial e dispositivos de entrada e saída.
- Programação em Assembly.
- Inicialização de sistemas e execução de programas.

O objetivo é compreender como os diferentes componentes trabalham em conjunto para formar um computador capaz de inicializar, processar instruções, utilizar memória e executar seu próprio software.

---

## 9. Autoria

**Jezebel de Oliveira Guedes**

Pós-graduação em Computação Aplicada — Eixo Indústria  
Instituto Federal de São Paulo (IFSP) — Campus Guarulhos

Projeto desenvolvido no contexto da disciplina Arquitetura, Organização e Redes de Computadores, como parte da iniciativa Projeto Garagem: do bit ao jogo.
