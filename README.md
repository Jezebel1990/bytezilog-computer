# ByteZilog — do bit ao jogo

Projeto desenvolvido no IFSP — Projeto Garagem.

O ByteZilog é um computador de 8 bits baseado no microprocessador Zilog Z80, desenvolvido com o objetivo de compreender a integração entre hardware, memória e programação em Assembly.

## Estrutura do projeto

- `pacman/` — código Assembly do jogo.
- `wokwi-simulation/` — simulação do computador no Wokwi.
- `asm/` — programas Assembly do computador Z80.
- `gravador/` — código Arduino e scripts Python para gravação e diagnóstico da EEPROM.
- `build/` — arquivos binários gerados durante a compilação.
- `diagnostico_tensao_backup.ino` — código auxiliar de diagnóstico.

## Hardware

O protótipo físico utiliza:

- Microprocessador Z80.
- EEPROM AT28C256.
- SRAM KM62256.
- Decodificador ETP74HC138N.
- Interface serial MC68B50P.
- Arduino Nano para geração de sinais de clock e programação da EEPROM.

A montagem utiliza protoboards e conexões sem soldagem.

## Software

O projeto utiliza Assembly Z80 para o desenvolvimento do programa e Python e Arduino para auxiliar na gravação e diagnóstico da memória.

## Estado do desenvolvimento

A simulação Wokwi e o desenvolvimento do software Assembly fazem parte do projeto.

O protótipo físico foi montado e o processo de gravação da EEPROM foi desenvolvido. Entretanto, a leitura de verificação da memória ainda apresenta divergências. A inicialização do programa diretamente no Z80 permanece pendente de validação.

## Instituição

Instituto Federal de Educação, Ciência e Tecnologia de São Paulo — IFSP.
