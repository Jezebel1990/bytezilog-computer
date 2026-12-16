import serial
import time

with serial.Serial("/dev/ttyUSB0", 115200, timeout=10) as s:
    time.sleep(2)
    s.reset_input_buffer()
    s.write(b"T")

    dados = s.read(45)

    if len(dados) != 45:
        print("Leitura incompleta:", len(dados), "bytes")
    else:
        for i in range(15):
            p = i * 3
            endereco = dados[p] * 256 + dados[p + 1]
            valor = dados[p + 2]
            print(f"Endereco 0x{endereco:04X}: 0x{valor:02X}")
