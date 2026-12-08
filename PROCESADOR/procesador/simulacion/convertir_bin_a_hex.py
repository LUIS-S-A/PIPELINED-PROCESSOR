#!/usr/bin/env python3
"""Convierte instrucciones binarias RISC-V little-endian a ocho hexadecimales por línea."""
import argparse
from pathlib import Path
from struct import iter_unpack


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('entrada', type=Path)
    parser.add_argument('salida', type=Path)
    args = parser.parse_args()
    try:
        datos = args.entrada.read_bytes()
        if not datos or len(datos) % 4:
            raise ValueError('El binario debe contener un numero no nulo de instrucciones completas de 4 bytes')
        with args.salida.open('w', encoding='ascii', newline='\n') as salida:
            for (palabra,) in iter_unpack('<I', datos):
                salida.write(f'{palabra:08X}\n')
    except (OSError, ValueError) as error:
        parser.exit(1, f'Error: {error}\n')
    print(f'{len(datos) // 4} instrucciones guardadas en {args.salida}')


if __name__ == '__main__':
    main()
