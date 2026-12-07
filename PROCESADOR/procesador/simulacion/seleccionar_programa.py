#!/usr/bin/env python3
"""Selecciona el programa que se leerá al inicializar una simulación nueva."""
import argparse
import os
from pathlib import Path
import tempfile


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('archivo_hex', nargs='?', type=Path)
    parser.add_argument('--rom', action='store_true', help='Usar Fibonacci/Collatz mediante programa_sel')
    parser.add_argument('--directorio-simulacion', type=Path, default=Path.cwd())
    args = parser.parse_args()
    if (args.archivo_hex is None) == (not args.rom):
        parser.error('Elegir un archivo hexadecimal o --rom, no ambos')
    temporal = None
    try:
        directorio = args.directorio_simulacion.resolve(strict=True)
        if not directorio.is_dir():
            raise ValueError('El directorio de simulacion no es una carpeta')
        contenido = ''
        if not args.rom:
            ruta = args.archivo_hex.resolve(strict=True)
            if not ruta.is_file():
                raise ValueError('La entrada no es un archivo')
            with ruta.open('rb'):
                pass
            if '\n' in str(ruta) or '\r' in str(ruta):
                raise ValueError('La ruta debe caber en una linea')
            contenido = str(ruta) + '\n'
        destino = directorio / 'programa_seleccionado.txt'
        # No perder una selección válida si falla la comprobación o escritura.
        with tempfile.NamedTemporaryFile(mode='w', encoding='utf-8', newline='\n', dir=directorio, delete=False) as salida:
            temporal = Path(salida.name)
            salida.write(contenido)
        os.replace(temporal, destino)
        temporal = None
    except (OSError, ValueError) as error:
        parser.exit(1, f'Error: {error}\n')
    finally:
        if temporal is not None:
            temporal.unlink(missing_ok=True)
    print(f'Seleccion guardada en: {destino}')
    print('Programa: ' + ('ROM internas (programa_sel=0/1)' if args.rom else str(ruta)))
    print(f'Termina la simulacion e inicializala de nuevo desde: {directorio}')


if __name__ == '__main__':
    main()
