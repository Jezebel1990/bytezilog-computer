# 👻 BYTEZILOG 🥠

## PAC-MAN — DO BIT AO JOGO

**Projeto Garagem — IFSP**

O ByteZilog é um projeto de desenvolvimento de um computador experimental de 8 bits baseado no microprocessador Zilog Z80. A proposta integra conceitos de arquitetura de computadores, eletrônica digital, organização de memória e programação em Assembly, utilizando como aplicação um jogo inspirado no clássico Pac-Man.

O projeto contempla o desenvolvimento do hardware em protoboard, a programação em Assembly Z80, a gravação da memória EEPROM e a utilização de recursos auxiliares para geração de clock e programação dos componentes.

---

## 🎯 Objetivos

- Desenvolver um computador experimental de 8 bits utilizando o microprocessador Zilog Z80.
- Aplicar conceitos de arquitetura de computadores e sistemas digitais.
- Implementar a organização de memória ROM e RAM.
- Desenvolver um jogo inspirado no Pac-Man utilizando exclusivamente Assembly Z80.
- Utilizar uma memória EEPROM para armazenar o programa.
- Implementar a comunicação serial por meio do circuito MC68B50P.
- Utilizar o Arduino Nano como ferramenta auxiliar para gravação da EEPROM e geração dos sinais de clock.
- Construir e testar a arquitetura utilizando protoboards e componentes eletrônicos.

## 🖥️ Arquitetura do sistema

O computador experimental utiliza o microprocessador Zilog Z80 como unidade central de processamento, memória EEPROM para armazenamento do programa e memória SRAM para utilização durante a execução.

A arquitetura também contempla o circuito MC68B50P, responsável pela interface de comunicação serial, e o circuito integrado 74HC138N, utilizado na decodificação de endereços.

### Principais componentes

| Componente | Função |
|---|---|
| Zilog Z80 — Z0840006PSC | Microprocessador de 8 bits |
| AT28C256-20PI | Memória EEPROM de 32 KB |
| KM62256 | Memória SRAM de 32 KB |
| ETP74HC138N | Decodificação de endereços |
| MC68B50P | Interface de comunicação serial |
| Arduino Nano V3 | Gravação da EEPROM e geração de clocks |
| SN74HC595N (2 unidades) | Expansão de saídas utilizada no gravador da EEPROM |
| MB102 | Alimentação de 5 V |
| Protoboards e jumpers | Montagem dos circuitos |

## 🧩 Projeto da placa PCB no KiCad

Além da montagem física em protoboard, foi desenvolvido um projeto de placa de circuito impresso (PCB) utilizando o software KiCad, como representação da organização dos principais componentes da arquitetura ByteZilog.

O projeto apresenta uma representação gráfica dos componentes principais do computador experimental, incluindo o microprocessador Zilog Z80, as memórias EEPROM AT28C256 e SRAM KM62256, o decodificador de endereços 74HC138N e a interface serial MC68B50P.

### Visualização da placa

![Projeto da placa PCB do ByteZilog desenvolvido no KiCad](hardware/kicad/ByteZilog_KiCad_Apresentacao/pcb_preview.png)

### Arquivo do projeto

- [Abrir ou baixar o projeto da placa PCB no KiCad](hardware/kicad/ByteZilog_KiCad_Apresentacao/ByteZilog_Apresentacao.kicad_pcb)
- [Arquivo de projeto KiCad](hardware/kicad/ByteZilog_KiCad_Apresentacao/ByteZilog_Apresentacao.kicad_pro)
- [Documentação da placa](hardware/kicad/ByteZilog_KiCad_Apresentacao/LEIA-ME.txt)

*Representação preliminar desenvolvida para documentação e apresentação do projeto. A placa não possui roteamento completo nem validação elétrica final para fabricação.*

## 🧠 Organização da memória

A arquitetura utiliza uma memória de 64 KB, dividida entre a EEPROM e a SRAM.

| Faixa de endereços | Memória | Capacidade |
|---|---|---:|
| 0000h–7FFFh | EEPROM AT28C256 | 32 KB |
| 8000h–FFFFh | SRAM KM62256 | 32 KB |

A EEPROM armazena o programa executável do computador, enquanto a SRAM disponibiliza espaço para dados e operações durante a execução.

## 🎮 O jogo Pac-Man

O programa foi desenvolvido em Assembly Z80, com lógica própria para movimentação do jogador, movimentação dos fantasmas, coleta de pontos e controle da partida.

A representação do jogo utiliza caracteres em um ambiente de terminal.

### Elementos do jogo

| Símbolo | Representação |
|---|---|
| C | Jogador |
| M | Fantasmas |
| . | Pontos |
| * | Power pill |

### Controles

| Tecla | Ação |
|---|---|
| W | Movimentar para cima |
| A | Movimentar para a esquerda |
| S | Movimentar para baixo |
| D | Movimentar para a direita |
| R | Reiniciar |
| Q | Sair |

O desenvolvimento do jogo utiliza exclusivamente Assembly Z80. A interface gráfica desenvolvida para o projeto permite representar visualmente a aplicação em um ambiente computacional.

## 🧩 Desenvolvimento em Assembly

O código-fonte foi organizado em módulos para facilitar a manutenção e a separação das responsabilidades.

```text
bytezilog/
├── asm/
│   ├── boot.asm
│   ├── memory.asm
│   ├── serial.asm
│   ├── monitor.asm
│   └── pacman.asm
├── build/
│   ├── bytezilog_final.bin
│   └── bytezilog_final_eeprom.bin
├── gravador/
│   ├── gravador.ino
│   ├── enviar_eeprom.py
│   └── verificar_eeprom.py
├── emulador/
│   ├── bytezilog_emulador.c
│   ├── bytezilog_emulador
│   ├── bytezilog_grafico_arcade_corrigido.py
│   └── LEIA-ME.txt
├── hardware/
│   └── kicad/
└── README.md
```

### Módulos do programa

- `boot.asm`: inicialização do programa.
- `memory.asm`: definições relacionadas à organização da memória.
- `serial.asm`: rotinas de comunicação serial.
- `monitor.asm`: estrutura de inicialização e direcionamento da aplicação.
- `pacman.asm`: implementação da lógica do jogo.

## 🛠️ Ambiente de desenvolvimento

O desenvolvimento e os testes utilizaram o ambiente Debian 12 em máquina virtual.

Principais ferramentas:

- Debian 12.
- Arduino CLI.
- Arduino Nano V3.
- Pasmo — montador Assembly Z80.
- Python 3.
- GCC — compilador do emulador.
- Biblioteca Z80Ex — emulação do processador Z80.
- Tkinter — interface gráfica Python.
- Wokwi — simulação de circuitos.
- Git e GitHub.
- KiCad — desenvolvimento da representação da placa PCB.

### Compilação do Assembly

A partir do diretório do projeto:

```bash
cd ~/bytezilog
mkdir -p build
pasmo --bin asm/boot.asm build/bytezilog_final.bin
```

### Preparação da imagem para a EEPROM

A memória AT28C256 possui capacidade de 32.768 bytes. O arquivo binário é completado com `FFh` até atingir o tamanho total da memória.

```bash
python3 -c "from pathlib import Path; p=Path('build/bytezilog_final.bin'); d=p.read_bytes(); Path('build/bytezilog_final_eeprom.bin').write_bytes(d.ljust(32768, b'\xff')[:32768])"
```

## 💾 Gravação da EEPROM

A gravação da memória AT28C256 foi realizada utilizando o Arduino Nano e dois circuitos integrados SN74HC595N conectados em cascata.

O Arduino controla o processo de gravação, enviando os dados e os sinais necessários para a programação da memória.

O procedimento contempla:

1. Preparação do arquivo binário com 32.768 bytes.
2. Envio dos dados pelo computador ao Arduino Nano.
3. Controle dos sinais de endereço e dados.
4. Programação da memória EEPROM.
5. Leitura posterior dos dados gravados.
6. Comparação entre o conteúdo gravado e o arquivo original.

### Verificação da conexão USB

Para identificar o Arduino Nano conectado à máquina virtual:

```bash
lsusb
```

```bash
~/local/bin/arduino-cli board list
```

Para verificar a porta serial:

```bash
ls -l /dev/ttyUSB0
```

Caso necessário, a listagem das portas disponíveis pode ser consultada com:

```bash
ls /dev/ttyUSB*
```

### Permissão de acesso à porta serial

Para adicionar o usuário ao grupo responsável pelo acesso às portas seriais:

```bash
sudo usermod -aG dialout sysadmin
```

Depois, reinicie a máquina virtual para aplicar a alteração:

```bash
sudo reboot
```

### Compilação e envio do gravador

Na pasta do projeto:

```bash
cd ~/bytezilog
```

Compilar o programa do gravador:

```bash
~/local/bin/arduino-cli compile --fqbn arduino:avr:nano:cpu=atmega328old gravador
```

Enviar o programa ao Arduino Nano:

```bash
~/local/bin/arduino-cli upload -p /dev/ttyUSB0 --fqbn arduino:avr:nano:cpu=atmega328old gravador
```

### Envio dos dados para a EEPROM

Executar:

```bash
python3 gravador/enviar_eeprom.py
```

### Verificação da EEPROM

Após a gravação, executar:

```bash
python3 gravador/verificar_eeprom.py
```

**Resultado registrado:**

- Total de bytes verificados: 32.768.
- Bytes corretos: 32.768.
- Erros de endereço: 0.
- Erros de conteúdo: 0.

## ⏱️ Geração dos sinais de clock

O Arduino Nano também é utilizado para gerar os sinais de clock necessários ao funcionamento dos circuitos.

A configuração utiliza os temporizadores internos do ATmega328P, considerando o clock de 16 MHz do Arduino Nano.

| Saída Arduino | Frequência | Destino |
|---|---:|---|
| D9 | 4 MHz | Z80 — pino 6 (CLK) |
| D11 | 2 MHz | MC68B50P — pino 14 (E) |
| D6 | Aproximadamente 9.615 Hz | MC68B50P — pinos 3 e 4 |

O Arduino Nano funciona como recurso auxiliar para geração dos sinais de temporização utilizados pela arquitetura experimental.

### Envio do programa de clock

Para identificar a porta serial:

```bash
~/local/bin/arduino-cli board list
```

Enviar o programa de clock:

```bash
~/local/bin/arduino-cli upload -p /dev/ttyUSB0 --fqbn arduino:avr:nano:cpu=atmega328 ~/bytezilog_clock
```

## 🔄 Inicialização do hardware físico

A montagem física utiliza o Z80, as memórias, o circuito de decodificação, a interface serial e os circuitos auxiliares de alimentação e temporização.

O circuito de reset utiliza um botão com resistor de pull-up de 10 kΩ. O sinal de reset é ativo em nível baixo.

### Procedimento de reset

1. Alimentar o circuito com 5 V.
2. Verificar a presença dos sinais de clock.
3. Pressionar brevemente o botão de reset.
4. Soltar o botão para liberar o processador.

## 🕹️ Interface gráfica e emulação Z80

Além da implementação em Assembly Z80, foi desenvolvido um emulador baseado na biblioteca Z80Ex, acompanhado de uma interface gráfica para representar visualmente o jogo.

O emulador executa a imagem binária do programa em um ambiente computacional, permitindo explorar a aplicação sem necessidade de conectar o hardware físico.

### Arquivos utilizados

```text
emulador/
├── bytezilog_emulador.c
├── bytezilog_emulador
├── bytezilog_grafico_arcade_corrigido.py
└── LEIA-ME.txt
```

### Requisitos

- GCC.
- Biblioteca Z80Ex.
- Python 3.
- Tkinter.

### Compilação do emulador

Na raiz do repositório, executar:

```bash
cd ~/bytezilog-github
```

Compilar o emulador C vinculando a biblioteca Z80Ex:

```bash
gcc -O2 -Wall -Wextra \
emulador/bytezilog_emulador.c \
-lz80ex \
-o emulador/bytezilog_emulador
```

Esse procedimento gera o executável `bytezilog_emulador` dentro da pasta `emulador/`.

### Execução da interface gráfica

Após a compilação, executar:

```bash
python3 emulador/bytezilog_grafico_arcade_corrigido.py
```

A interface gráfica utiliza o emulador compilado e a imagem binária do programa armazenada na pasta `build/`.

A execução da emulação é independente do hardware físico, do Arduino Nano e da gravação da EEPROM.

### Controles

- W / A / S / D ou setas: movimentar.
- R: reiniciar.
- Q: sair.

## 🧪 Testes e resultados

| Teste | Resultado |
|---|---|
| Organização dos módulos Assembly Z80 | Desenvolvido |
| Compilação do código Assembly | Realizada |
| Geração do arquivo binário | Realizada |
| Preparação da imagem de 32 KB para EEPROM | Realizada |
| Desenvolvimento do gravador com Arduino Nano | Realizado |
| Gravação da EEPROM AT28C256 | Realizada |
| Verificação dos dados da EEPROM | 32.768 bytes corretos |
| Verificação de erros de endereço | 0 erros |
| Verificação de erros de conteúdo | 0 erros |
| Desenvolvimento da interface gráfica | Realizado |
| Desenvolvimento da montagem física em protoboard | Realizado |
| Configuração dos sinais de clock | Realizada |

## 📌 Estado do projeto

O ByteZilog reúne o desenvolvimento de um computador experimental de 8 bits baseado no microprocessador Zilog Z80, integrando arquitetura de hardware, programação em Assembly, organização de memória e comunicação serial.

O projeto contempla o desenvolvimento do jogo Pac-Man em Assembly Z80, a preparação do código de máquina, a gravação e verificação da memória EEPROM AT28C256 e a construção de um protótipo físico utilizando componentes eletrônicos em protoboards.

Também foram desenvolvidos um ambiente de emulação do processador Z80 e uma interface gráfica para representação visual do jogo, permitindo explorar a execução do programa em um ambiente computacional.

A utilização do Arduino Nano como recurso auxiliar possibilitou implementar o gravador de EEPROM e a geração dos sinais de clock necessários à arquitetura experimental.

O ByteZilog demonstra, de forma integrada, a aplicação prática de conceitos de eletrônica digital, arquitetura de computadores, sistemas embarcados e programação de baixo nível, desde a construção dos circuitos até o desenvolvimento de uma aplicação interativa inspirada no clássico Pac-Man.

## 📚 Referências

- Zilog. *Z80 CPU User Manual*.
- Microchip Technology. *AT28C256 — 256-Kbit Parallel EEPROM*.
- Motorola. *MC68B50 — Asynchronous Communications Interface Adapter*.
- Texas Instruments. *SN74HC595 — 8-Bit Shift Registers*.
- Arduino. *Arduino Nano — Documentation*.
- Pasmo. *Z80 Cross-Assembler Documentation*.

## 👨‍💻 Créditos

**Projeto ByteZilog — do bit ao jogo**

Projeto desenvolvido no contexto do Projeto Garagem do Instituto Federal de Educação, Ciência e Tecnologia de São Paulo (IFSP).

**Repositório GitHub:**

https://github.com/Jezebel1990/bytezilog-computer

**Simulação Wokwi:**

https://wokwi.com/projects/480891817388934145
