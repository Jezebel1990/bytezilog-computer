
import serial
import time
from pathlib import Path

esperado = Path("build/bytezilog_final_eeprom.bin").read_bytes()

with serial.Serial("/dev/ttyUSB0", 115200, timeout=60) as s:
    time.sleep(2)
    s.reset_input_buffer()
    s.write(b"R")
    recebido = s.read(32768 * 3)

if len(recebido) != 32768 * 3:
    print("Leitura incompleta:", len(recebido), "bytes")
    raise SystemExit

corretos = 0
erros_endereco = 0
erros_dados = 0
divergencias = []

for i in range(32768):
    p = i * 3
    endereco = recebido[p] * 256 + recebido[p+1]
    valor = recebido[p+2]

    if endereco != i:
        erros_endereco += 1

    if valor != esperado[i]:
        erros_dados += 1
        if len(divergencias) < 20:
            divergencias.append((i, valor, esperado[i]))

    if endereco == i and valor == esperado[i]:
        corretos += 1

print("Bytes corretos:", corretos, "/ 32768")
print("Erros de endereço:", erros_endereco)
print("Erros de conteúdo:", erros_dados)

for endereco, lido, original in divergencias:
    print(f"0x{endereco:04X}: lido 0x{lido:02X}, esperado 0x{original:02X}")
