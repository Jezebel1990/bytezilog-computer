
from pathlib import Path
import serial
import time
import sys

PORTA = "/dev/ttyUSB0"
BAUDRATE = 115200
ARQUIVO = Path("build/bytezilog_final_eeprom.bin")
TAMANHO = 32768

dados = ARQUIVO.read_bytes()

if len(dados) != TAMANHO:
    sys.exit(f"Erro: arquivo tem {len(dados)} bytes; esperado {TAMANHO}.")

print(f"Arquivo conferido: {len(dados)} bytes.")

with serial.Serial(PORTA, BAUDRATE, timeout=3) as arduino:
    time.sleep(2)

    # Aguarda o sinal READY enviado pelo Arduino.
    inicio = time.time()
    pronto = False

    while time.time() - inicio < 10:
        linha = arduino.readline().decode("ascii", errors="ignore").strip()
        if "READY" in linha:
            pronto = True
            break

    if not pronto:
        sys.exit("Erro: Arduino não enviou READY.")

    print("Arduino pronto. Iniciando gravação.")

    for endereco, valor in enumerate(dados):
        arduino.write(bytes([valor]))

        resposta = arduino.read(1)

        if resposta != b"K":
            sys.exit(
                f"Falha no endereço 0x{endereco:04X}. "
                f"Resposta recebida: {resposta!r}"
            )

        if (endereco + 1) % 1024 == 0:
            print(f"Gravados e verificados: {endereco + 1}/{TAMANHO}")

    resposta_final = arduino.read(1)

    if resposta_final != b"D":
        sys.exit(f"Erro na confirmação final: {resposta_final!r}")

    print("GRAVAÇÃO E VERIFICAÇÃO CONCLUÍDAS COM SUCESSO.")
