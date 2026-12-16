<div align="center">

# 🟡 BYTEZILOG
## PAC-MAN — DO BIT AO JOGO

### 🕹️ Um computador de 8 bits construído com Zilog Z80

**Do hardware à programação em Assembly: uma experiência prática de arquitetura e organização de computadores.**

[![Projeto IFSP](https://img.shields.io/badge/IFSP-Projeto%20Garagem-blue)](https://www.ifsp.edu.br/)
[![Processador](https://img.shields.io/badge/CPU-Zilog%20Z80-yellow)]
[![Linguagem](https://img.shields.io/badge/Linguagem-Assembly-orange)]
[![Status](https://img.shields.io/badge/Projeto-em%20desenvolvimento-blue)]

**Projeto Garagem — Instituto Federal de São Paulo (IFSP)**

</div>

---

# 📑 Sumário

1. [Sobre o projeto](#-sobre-o-projeto)
2. [Objetivos](#-objetivos)
3. [Arquitetura do computador](#-arquitetura-do-computador)
4. [Componentes utilizados](#-componentes-utilizados)
5. [Mapa de memória](#-mapa-de-memória)
6. [Funcionamento do sistema](#-funcionamento-do-sistema)
7. [Desenvolvimento em Assembly Z80](#-desenvolvimento-em-assembly-z80)
8. [Gravação da EEPROM](#-gravação-da-eeprom-at28c256)
9. [Verificação da memória](#-verificação-da-memória)
10. [Relógio do sistema](#-relógio-do-sistema)
11. [Emulador e interface gráfica](#-emulador-e-interface-gráfica)
12. [Organização dos arquivos](#-organização-dos-arquivos)
13. [Testes realizados](#-testes-realizados)
14. [Estado atual e próximos passos](#-estado-atual-e-próximos-passos)
15. [Referências](#-referências)
16. [Créditos](#-créditos)

---

# 🕹️ Sobre o projeto

O **ByteZilog** é um projeto educacional de construção de um computador de 8 bits baseado no microprocessador **Zilog Z80**.

A proposta é compreender, na prática, como os principais elementos de um computador se relacionam: processador, memória, sinais de controle, comunicação serial e execução de programas.

Como aplicação prática, foi desenvolvido um jogo inspirado no clássico Pac-Man, programado em Assembly Z80.

O projeto começou com uma simulação e evoluiu para a construção de um protótipo físico utilizando protoboards, componentes eletrônicos e um Arduino Nano como recurso auxiliar.

A proposta central é demonstrar o caminho entre a programação de baixo nível e a execução de um programa por um processador de 8 bits.

# 🎯 Objetivos

- Construir um computador funcional baseado no Zilog Z80.
- Compreender a comunicação entre CPU, memória e periféricos.
- Utilizar memória EEPROM para armazenar o programa.
- Utilizar SRAM para armazenamento temporário de dados.
- Desenvolver um jogo utilizando exclusivamente Assembly Z80.
- Implementar um processo de gravação e verificação da EEPROM.
- Desenvolver recursos de diagnóstico para auxiliar na montagem.
- Criar um ambiente de emulação e uma interface gráfica para visualizar o jogo.

# ⚡ Arquitetura do computador

O computador foi projetado em torno do processador Zilog Z80, com memória de programa, memória de dados, decodificação de endereços e interface serial.

| Componente | Função |
|---|---|
| Zilog Z80 | Processador de 8 bits |
| AT28C256 | EEPROM de 32 KB para armazenamento do programa |
| KM62256 | SRAM de 32 KB para dados e execução |
| ETP74HC138N | Decodificação de endereços |
| MC68B50P | Interface de comunicação serial |
| Arduino Nano | Geração de sinais de clock e programação da EEPROM |
| SN74HC595N (2 unidades) | Expansão de saídas para seleção dos endereços durante a gravação |

A montagem física utiliza protoboards e conexões sem soldagem.

## 🔌 Visão geral da arquitetura

```text
                 ┌──────────────────┐
                 │    ARDUINO NANO  │
                 │                  │
                 │ Clock do Z80     │
                 │ Clock da ACIA    │
                 │ Gravador EEPROM  │
                 └────────┬─────────┘
                          │
                          ▼
┌──────────────────────────────────────────┐
│                 ZILOG Z80                │
│             Processador 8 bits           │
└──────────────┬───────────────────────────┘
               │
       ┌───────┴────────┐
       │                │
       ▼                ▼
┌──────────────┐  ┌──────────────┐
│  AT28C256    │  │  KM62256     │
│  EEPROM      │  │  SRAM        │
│  Programa    │  │  Dados       │
└──────────────┘  └──────────────┘
       │                │
       └───────┬────────┘
               │
               ▼
       ┌──────────────┐
       │  MC68B50P    │
       │  Interface   │
       │  serial      │
       └──────────────┘
```

*Diagrama conceitual dos principais componentes. Não representa todas as conexões elétricas.*

# 🧩 Componentes utilizados

## Processador

**Zilog Z80 — Z0840006PSC**

É a unidade central de processamento do computador. Executa as instruções do programa armazenado na memória.

## Memória de programa

**AT28C256 — EEPROM de 32 KB**

Armazena o programa em Assembly convertido para código de máquina. Por ser uma memória não volátil, mantém os dados mesmo quando a alimentação é desligada.

## Memória de dados

**KM62256 — SRAM de 32 KB**

Utilizada como memória de acesso temporário durante a execução do programa.

## Decodificador

**ETP74HC138N**

Circuito lógico utilizado no projeto para auxiliar na seleção dos dispositivos de memória.

## Comunicação serial

**MC68B50P**

Circuito responsável pela interface serial do computador, permitindo a comunicação entre o sistema Z80 e o ambiente externo.

## Arduino Nano

O Arduino Nano é utilizado como recurso auxiliar para:

- Gerar o sinal de clock do Z80.
- Gerar os sinais de clock da interface serial.
- Controlar o processo de gravação da EEPROM.
- Auxiliar nos procedimentos de diagnóstico.

O Arduino não substitui o processador Z80 na execução do jogo.

## Expansores de saída

**2 × SN74HC595N**

Os dois registradores de deslocamento são utilizados temporariamente no gravador da EEPROM para disponibilizar os sinais necessários à seleção dos endereços da memória.

Eles não armazenam o jogo e não fazem parte da memória de programa ou de dados do computador.

# 💾 Mapa de memória

O espaço de endereçamento de 16 bits do Z80 permite endereçar até 64 KB.

No ByteZilog, o espaço foi dividido entre EEPROM e SRAM:

| Endereço inicial | Endereço final | Dispositivo | Capacidade |
|---|---|---|---|
| `0x0000` | `0x7FFF` | AT28C256 EEPROM | 32 KB |
| `0x8000` | `0xFFFF` | KM62256 SRAM | 32 KB |

Representação:

```text
FFFFh ┌──────────────────────┐
      │                      │
      │       SRAM           │
      │       KM62256        │
      │       32 KB          │
8000h ├──────────────────────┤
      │                      │
      │       EEPROM         │
      │       AT28C256       │
      │       32 KB          │
0000h └──────────────────────┘
```

A EEPROM contém o programa que será executado pelo Z80. A SRAM disponibiliza espaço para dados temporários e variáveis utilizados durante a execução.

# 🔄 Funcionamento do sistema

O funcionamento previsto para o computador segue estas etapas:

1. O programa é desenvolvido em Assembly Z80.
2. O código Assembly é convertido em código de máquina.
3. O arquivo binário é preparado para ocupar a capacidade da EEPROM.
4. O gravador transfere o conteúdo para a AT28C256.
5. A memória é lida novamente para verificar se os dados foram gravados corretamente.
6. A EEPROM é instalada no computador.
7. O Z80 recebe o sinal de clock e executa as instruções armazenadas.
8. A interface serial permite a comunicação com o sistema externo.

A execução no hardware físico ainda depende da validação completa da montagem e dos sinais de controle.

# 📝 Desenvolvimento em Assembly Z80

O jogo foi desenvolvido em Assembly, linguagem de baixo nível que permite trabalhar diretamente com as instruções do processador.

O projeto foi organizado em módulos para separar as responsabilidades do sistema.

| Arquivo | Responsabilidade |
|---|---|
| `boot.asm` | Ponto de entrada e inicialização |
| `memory.asm` | Definições relacionadas à memória |
| `serial.asm` | Rotinas de comunicação serial |
| `monitor.asm` | Inicialização do monitor |
| `pacman.asm` | Lógica e funcionamento do jogo |

O arquivo `boot.asm` reúne os módulos e inicia o fluxo de execução.

O jogo utiliza caracteres para representar os elementos do labirinto:

| Símbolo | Representação |
|---|---|
| `.` | Ponto de coleta |
| `*` | Pílula especial |
| `C` | Pac-Man |
| `M` | Fantasma |
| `#` | Parede |

## Controles do jogo

| Tecla | Ação |
|---|---|
| `W` ou seta para cima | Mover para cima |
| `A` ou seta para esquerda | Mover para esquerda |
| `S` ou seta para baixo | Mover para baixo |
| `D` ou seta para direita | Mover para direita |
| `R` | Reiniciar |
| `Q` | Sair do jogo |

A lógica do jogo é implementada em Assembly. A interface gráfica do emulador é responsável por interpretar a saída e apresentar os elementos visualmente.

## Compilação do Assembly

O projeto utiliza o montador Pasmo.

Exemplo de compilação a partir da pasta do projeto:

```bash
cd ~/bytezilog
pasmo --bin asm/boot.asm build/bytezilog_final.bin
```

O arquivo resultante é o binário do programa.

A imagem destinada à EEPROM é preparada com 32.768 bytes, correspondentes à capacidade total da AT28C256.

Arquivo utilizado:

```text
build/bytezilog_final_eeprom.bin
```

# 💽 Gravação da EEPROM AT28C256

Uma das etapas importantes do projeto foi desenvolver um gravador para transferir o programa Assembly compilado para a memória EEPROM.

A AT28C256 possui 15 linhas de endereço e 8 linhas de dados, permitindo armazenar 32.768 posições de um byte.

O Arduino Nano foi utilizado para controlar a transferência dos dados.

## Por que foi necessário gravar a EEPROM?

O Z80 precisa encontrar as instruções do programa na memória para começar sua execução.

O arquivo Assembly não é executado diretamente pelo processador. Primeiro, ele precisa ser convertido em código de máquina e armazenado em uma memória que o Z80 consiga acessar.

A EEPROM mantém o programa armazenado mesmo após o desligamento da alimentação.

Por isso, a gravação é uma etapa necessária para disponibilizar o programa ao computador físico.

## Funcionamento do gravador

O gravador utiliza:

- Arduino Nano.
- Dois registradores SN74HC595N.
- EEPROM AT28C256.
- Linhas de endereço.
- Linhas de dados.
- Sinais de controle da memória.

Os dois SN74HC595N são conectados em cascata para disponibilizar os sinais de endereço necessários à seleção das posições da EEPROM.

O Arduino controla os registradores, os dados e os sinais de gravação.

## Organização das conexões do gravador

### Arduino Nano e primeiro SN74HC595N

| Arduino Nano | SN74HC595N | Função |
|---|---|---|
| D2 | Pino 14 | SER |
| D3 | Pino 11 | SRCLK |
| D4 | Pino 12 | RCLK |

### Conexão entre os dois SN74HC595N

| Primeiro CI | Segundo CI | Função |
|---|---|---|
| Pino 9 | Pino 14 | Encadeamento dos dados |
| Pino 11 | Pino 11 | Clock de deslocamento |
| Pino 12 | Pino 12 | Clock de armazenamento |

### Saídas dos registradores e endereços da EEPROM

| Primeiro SN74HC595N | AT28C256 |
|---|---|
| Pino 15 | A0 — pino 10 |
| Pino 1 | A1 — pino 9 |
| Pino 2 | A2 — pino 8 |
| Pino 3 | A3 — pino 7 |
| Pino 4 | A4 — pino 6 |
| Pino 5 | A5 — pino 5 |
| Pino 6 | A6 — pino 4 |
| Pino 7 | A7 — pino 3 |

| Segundo SN74HC595N | AT28C256 |
|---|---|
| Pino 15 | A8 — pino 25 |
| Pino 1 | A9 — pino 24 |
| Pino 2 | A10 — pino 21 |
| Pino 3 | A11 — pino 23 |
| Pino 4 | A12 — pino 2 |
| Pino 5 | A13 — pino 26 |
| Pino 6 | A14 — pino 1 |

### Linhas de dados

| Arduino Nano | AT28C256 |
|---|---|
| D5 | D0 — pino 11 |
| D6 | D1 — pino 12 |
| D7 | D2 — pino 13 |
| D8 | D3 — pino 15 |
| D9 | D4 — pino 16 |
| D10 | D5 — pino 17 |
| D11 | D6 — pino 18 |
| D12 | D7 — pino 19 |

### Sinais de controle

| Arduino Nano | AT28C256 | Sinal |
|---|---|---|
| A0 | Pino 27 | /WE |
| A1 | Pino 20 | /CE |
| A2 | Pino 22 | /OE |

Os sinais de controle da EEPROM são ativos em nível baixo. Foram previstos resistores de pull-up de 10 kΩ para manter os sinais em nível alto quando não estiverem sendo acionados pelo Arduino.

### Alimentação dos circuitos

| Componente | Alimentação |
|---|---|
| SN74HC595N | Pino 16 em +5 V e pino 8 em GND |
| AT28C256 | Pino 28 em +5 V e pino 14 em GND |

Nos SN74HC595N, os pinos de controle devem permanecer configurados para operação normal: SRCLR em nível alto e OE em nível baixo.

A montagem utiliza desacoplamento com capacitores de 100 nF próximos aos circuitos integrados.

**Observação:** esta tabela documenta a organização de conexões do gravador. Antes de qualquer remontagem, as ligações devem ser conferidas com o esquema e a montagem física efetivamente utilizada.

## Processo de gravação

O processo foi organizado da seguinte maneira:

1. O computador disponibiliza o arquivo binário.
2. O Arduino recebe os dados pela comunicação USB/serial.
3. Os registradores SN74HC595N selecionam o endereço da EEPROM.
4. O Arduino disponibiliza o byte correspondente nas linhas de dados.
5. Os sinais de controle executam a operação de escrita.
6. O procedimento é repetido para os endereços seguintes.
7. Após a gravação, o conteúdo da EEPROM é lido para comparação com o arquivo original.

O processo utiliza gravação por byte, permitindo controlar individualmente os endereços e os dados transferidos.

## Segurança e cuidados durante a programação

- Conferir a alimentação de 5 V antes da gravação.
- Manter o GND comum entre o Arduino e o circuito do gravador.
- Não conectar simultaneamente sinais que tenham funções conflitantes.
- Durante a programação, o pino D9 do Nano é utilizado como linha de dados D4.
- Portanto, a conexão de D9 com o clock do Z80 deve estar desconectada durante essa operação.
- Não remover a referência de GND comum entre os circuitos.
- Conferir a posição e a orientação dos circuitos integrados antes de alimentar a montagem.

# ✅ Verificação da memória

Após a gravação, foi utilizado um script Python para ler e comparar o conteúdo da EEPROM com o arquivo binário esperado.

A verificação foi executada com:

```bash
cd ~/bytezilog
python3 gravador/verificar_eeprom.py
```

## Resultado obtido

<details>
<summary><strong>📊 Resultado da verificação da AT28C256</strong></summary>

```text
Bytes corretos: 32768 / 32768
Erros de endereço: 0
Erros de conteúdo: 0
```

**Resultado:** todos os 32.768 bytes foram lidos e comparados corretamente.

</details>

Esse resultado confirma que o conteúdo da EEPROM corresponde ao arquivo esperado, sem divergências de endereço ou conteúdo.

A verificação confirma a gravação da memória. Ela não representa, por si só, a validação da execução do programa pelo Z80 físico.

# ⏱️ Relógio do sistema

O Arduino Nano também foi configurado para gerar os sinais de clock necessários ao projeto.

A configuração utiliza o microcontrolador ATmega328P, com frequência de referência de 16 MHz.

| Pino do Nano | Frequência | Destino |
|---|---:|---|
| D9 | 4 MHz | Clock do Z80 |
| D11 | 2 MHz | Entrada E do MC68B50P |
| D6 | Aproximadamente 9.615 Hz | Clocks RX/TX do MC68B50P |

A geração utiliza os temporizadores internos do ATmega328P.

A configuração do clock é independente do processo de gravação da EEPROM: durante a programação, D9 é utilizado como linha de dados; na configuração de operação do computador, D9 é utilizado como clock do Z80.

# 🖥️ Emulador e interface gráfica

Além do protótipo físico, foi desenvolvido um ambiente de emulação para executar e visualizar o programa no computador.

O emulador utiliza a biblioteca Z80Ex para simular a execução das instruções do Z80.

Uma interface em Python apresenta visualmente o labirinto e os elementos do jogo, permitindo acompanhar a execução sem depender apenas da visualização de caracteres no terminal.

A interface gráfica inclui:

- Labirinto com paredes azuis.
- Pac-Man representado por um personagem amarelo animado.
- Fantasmas representados por personagens coloridos.
- Pontos de coleta.
- Pílulas especiais.
- Informações do jogo.
- Controles por teclado.

## Separação entre emulador e hardware

É importante distinguir os dois ambientes:

**Emulador:** executa o programa no computador, utilizando uma implementação de CPU Z80 e uma interface gráfica em Python.

**Protótipo físico:** utiliza o processador Z80 real, EEPROM, SRAM, decodificador e interface serial montados em protoboard.

A interface gráfica não é gravada na EEPROM e não é executada pelo Z80. Ela é um programa independente que roda no computador.

A interface apresenta visualmente os dados produzidos pelo ambiente de emulação. A lógica do jogo permanece no Assembly Z80.

As definições de portas de entrada e saída utilizadas no emulador ainda precisam ser confrontadas com a implementação física da interface serial. Portanto, a execução gráfica não comprova, isoladamente, o funcionamento da comunicação serial no circuito físico.

# 📂 Organização dos arquivos

Estrutura principal do repositório:

```text
bytezilog-computer/
│
├── asm/
│   ├── boot.asm
│   ├── memory.asm
│   ├── serial.asm
│   ├── monitor.asm
│   └── pacman.asm
│
├── pacman/
│   └── arquivos relacionados ao jogo
│
├── gravador/
│   ├── gravador.ino
│   ├── enviar_eeprom.py
│   └── verificar_eeprom.py
│
├── build/
│   ├── bytezilog_final.bin
│   └── bytezilog_final_eeprom.bin
│
├── wokwi-simulation/
│   └── arquivos da simulação
│
├── emulador/
│   ├── bytezilog_emulador.c
│   ├── bytezilog_grafico_arcade_corrigido.py
│   └── LEIA-ME.txt
│
├── diagnostico_tensao_backup.ino
│
└── README.md
```

A estrutura representa os diretórios principais do projeto. Arquivos auxiliares podem ser adicionados conforme a evolução do desenvolvimento.

# 🧪 Testes realizados

| Teste | Resultado |
|---|---|
| Desenvolvimento do programa em Assembly | Realizado |
| Geração do binário do programa | Realizada |
| Preparação da imagem de 32 KB para EEPROM | Realizada |
| Gravação da EEPROM | Realizada |
| Leitura e comparação dos 32.768 bytes | Aprovada |
| Verificação de erros de endereço | Nenhum erro |
| Verificação de erros de conteúdo | Nenhum erro |
| Emulação do programa no computador | Realizada |
| Interface gráfica do jogo | Executada |
| Inicialização completa no Z80 físico | Pendente de validação |
| Comunicação serial no hardware físico | Pendente de validação |

# 🚧 Estado atual e próximos passos

O ByteZilog passou pelas etapas de desenvolvimento do programa, preparação do binário, implementação do gravador e verificação do conteúdo da EEPROM.

A interface gráfica do emulador também foi desenvolvida e executada no computador.

As próximas etapas estão concentradas na validação do protótipo físico:

1. Conferir a montagem dos circuitos integrados e as conexões.
2. Reinstalar a EEPROM gravada no computador Z80.
3. Configurar o Arduino Nano para geração dos clocks de operação.
4. Validar o reset e a inicialização do processador.
5. Verificar a comunicação entre o Z80 e a interface MC68B50P.
6. Testar a execução do programa no hardware físico.

O projeto permanece em desenvolvimento até a validação da execução do jogo diretamente no computador construído.

# 🔗 Referências

- [Simulação do projeto no Wokwi](https://wokwi.com/projects/480891817388934145)
- [Repositório ByteZilog no GitHub](https://github.com/Jezebel1990/bytezilog-computer)
- [Zilog Z80 — documentação do processador](https://www.zilog.com/)
- [Microchip — documentação de memórias e microcontroladores](https://www.microchip.com/)

# 👩‍💻 Créditos

**Desenvolvido por:** Jezebel de Oliveira Guedes

**Instituição:** Instituto Federal de Educação, Ciência e Tecnologia de São Paulo — IFSP

**Campus:** Guarulhos

**Curso:** Pós-graduação em Computação Aplicada

**Eixo:** Indústria

**Projeto:** Projeto Garagem — ByteZilog: do bit ao jogo

---

<div align="center">

### 🟡 BYTEZILOG — DO BIT AO JOGO

**Uma jornada entre eletrônica, arquitetura de computadores e programação de baixo nível.**

`Z80` • `ASSEMBLY` • `EEPROM` • `SRAM` • `PAC-MAN`

</div>
