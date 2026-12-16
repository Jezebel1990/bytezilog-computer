import serial
import time

correcoes = [
    ("7FFCFF", "0x7FFC"),
    ("7FFFFF", "0x7FFF")
]

with serial.Serial("/dev/ttyUSB0", 115200, timeout=3) as s:
    time.sleep(2)
    s.reset_input_buffer()

    for comando, endereco in correcoes:
        for tentativa in range(3):
            s.write((comando + "\n").encode())
            resposta = s.readline().decode().strip()
            print(endereco, "tentativa", tentativa + 1, ":", resposta)

            if resposta != "K":
                print("Falha. Interrompendo.")
                raise SystemExit
