#!/usr/bin/env python3
"""
Monta pacman.S e gera pacman_data.h (array C) para ser embutido no EEPROM.
Pré-requisito: sjasmplus instalado.
  - Linux : sudo apt install sjasmplus
  - macOS : brew install sjasmplus
  - Windows: baixe o binário em https://github.com/z00m128/sjasmplus/releases
"""
import subprocess, pathlib, sys

SRC  = "pacman.S"
BIN  = "pacman.bin"
HEAD = "pacman_data.h"

def main():
    print(f"[1/3] Montando {SRC} -> {BIN}")
    subprocess.run(["sjasmplus", SRC, f"--raw={BIN}"], check=True)

    print(f"[2/3] Lendo {BIN}")
    data = pathlib.Path(BIN).read_bytes()
    print(f"      {len(data)} bytes")
    if len(data) > 32768:
        sys.exit("ERRO: programa maior que 32 KiB (EEPROM cheia)")

    print(f"[3/3] Gerando {HEAD}")
    with open(HEAD, "w") as f:
        f.write("/* gerado por build_pacman.py — NÃO editar */\n")
        f.write("#pragma once\n")
        f.write("#include <stdint.h>\n\n")
        f.write(f"const unsigned int pacman_data_len = {len(data)};\n")
        f.write(f"const unsigned char pacman_data[{len(data)}] = {{\n")
        for i in range(0, len(data), 16):
            row = ", ".join(f"0x{b:02X}" for b in data[i:i+16])
            f.write(f"  {row},\n")
        f.write("};\n")

    print("OK")

if __name__ == "__main__":
    main()