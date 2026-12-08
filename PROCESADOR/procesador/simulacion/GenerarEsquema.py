#!/usr/bin/env python3
"""Representa la netlist estructural como BDE SCHM0102; no reemplaza Bde2Vhdl.

Emite a stdout. La regeneración/DRC nativa debe hacerse en Active-HDL.
"""
from collections import defaultdict
from pathlib import Path
import re

ROOT = Path(__file__).resolve().parents[1]


def parentesis(texto, inicio):
    nivel = 1
    for fin in range(inicio + 1, len(texto)):
        nivel += (texto[fin] == '(') - (texto[fin] == ')')
        if nivel == 0:
            return texto[inicio + 1:fin], fin + 1
    raise ValueError('Parentesis VHDL sin cerrar')


def interfaces():
    resultado = {}
    for archivo in (ROOT / 'fuentes').glob('*.vhd'):
        texto = re.sub(r'--[^\n]*', '', archivo.read_text())
        for entidad in re.finditer(r'\bentity\s+(\w+)\s+is', texto, re.I):
            nombre = entidad[1]
            comienzo = re.search(r'\bport\s*\(', texto[entidad.end():], re.I)
            if comienzo is None:
                continue
            inicio = entidad.end() + comienzo.end() - 1
            contenido, _ = parentesis(texto, inicio)
            puertos = []
            for declaracion in contenido.split(';'):
                m = re.fullmatch(r'\s*([\w,\s]+):\s*(in|out)\s+(std_logic(?:_vector)?)(.*?)\s*', declaracion, re.I | re.S)
                if m is None:
                    raise ValueError(f'Puerto no soportado: {nombre}: {declaracion}')
                numeros = re.findall(r'\d+', m[4])
                ancho = int(numeros[0]) - int(numeros[1]) + 1 if numeros else 1
                puertos.extend((p.strip(), m[2].upper(), ancho) for p in m[1].split(','))
            resultado[nombre.lower()] = puertos
    return resultado


def netlist():
    texto = re.sub(r'--[^\n]*', '', (ROOT / 'compile/ProcesadorSegmentado.vhd').read_text())
    resultado = []
    for m in re.finditer(r'(\w+)\s*:\s*entity\s+work\.(\w+)(?:\s*\(\w+\))?\s+port\s+map\s*\(', texto, re.I):
        contenido, _ = parentesis(texto, m.end() - 1)
        puertos = dict(re.findall(r'(\w+)\s*=>\s*([^,]+)', contenido))
        resultado.append((m[1], m[2], {k: v.strip() for k, v in puertos.items()}))
    return resultado


POSICIONES = {
    'ContadorPC': (500, 500), 'MemoriaInstrucciones': (500, 1500),
    'RegistroIFID': (2100, 500), 'BancoRegistros': (3700, 500),
    'Decodificacion': (3700, 1600), 'SelectorInmediato': (3700, 3100),
    'ConcatenadorInmediato': (3700, 3700), 'ExtensorSigno': (3700, 4200),
    'GeneradorDesplazamientoSalto': (3700, 4700), 'RegistroIDEX': (5300, 500),
    'Reenvio': (6900, 500), 'Riesgos': (6900, 1900),
    'SelectorOperandoALU': (6900, 3000), 'UnidadALU': (6900, 3600),
    'Flujo': (6900, 4200), 'RegistroEXMEM': (8500, 500),
    'MemoriaDatos': (10100, 500), 'RegistroMEMWB': (11700, 500),
    'SelectorEscrituraWB': (13300, 500),
}


def generar():
    tipos = interfaces()
    instancias = netlist()
    simbolos, pines = {}, {}
    for _, entidad, _ in instancias:
        if entidad in simbolos:
            continue
        puertos = tipos[entidad.lower()]
        contadores = {'IN': 0, 'OUT': 0}
        locales = []
        formas = ['RECT 1, -1, 0\n{\n AREA (20,0,1080,%d)\n}' % (max(sum(d == 'IN' for _, d, _ in puertos), sum(d == 'OUT' for _, d, _ in puertos)) * 65 + 80)]
        for j, (nombre, direccion, ancho) in enumerate(puertos):
            pid = 2 + j * 2
            contadores[direccion] += 1
            x = 0 if direccion == 'IN' else 1100
            y = contadores[direccion] * 65
            etiqueta = nombre if ancho == 1 else f'{nombre}({ancho-1}:0)'
            locales.append((pid, nombre, direccion, ancho, x, y))
            formas.append(f'PIN {pid}, 0, 0\n{{\n COORD ({x},{y})\n VARIABLES\n {{\n #NAME="{etiqueta}"\n #DIRECTION="{direccion}"\n #LENGTH="20"\n #NUMBER="0"\n' + (' #DOWNTO="1"\n' if ancho > 1 else '') + ' }\n LINE 2, 0, 0\n {\n POINTS ( (0,0), (%d,0) )\n }\n}' % (20 if direccion == 'IN' else -20))
            tx = 25 if direccion == 'IN' else 1075 - len(etiqueta) * 11
            formas.append(f'TEXT {pid+1}, 0, 0\n{{\n TEXT "$#NAME"\n RECT ({tx},{y-20},{tx+len(etiqueta)*11},{y+10})\n ALIGN {4 if direccion=="IN" else 6}\n MARGINS (1,1)\n PARENT {pid}\n}}')
        alto = max(contadores.values()) * 65 + 80
        simbolos[entidad] = f'SYMBOL "#default" "{entidad}" "{entidad}"\n{{\n HEADER\n {{\n VARIABLES\n {{\n #DESCRIPTION=""\n #LANGUAGE="VHDL"\n #HDL_ENTRIES=\n"library ieee;\\n"+\n"use ieee.std_logic_1164.all;"\n }}\n }}\n PAGE ""\n {{\n PAGEHEADER\n {{\n RECT (0,0,1100,{alto})\n FREEID {2+len(puertos)*2}\n }}\n BODY\n {{\n' + '\n'.join(formas) + '\n }\n }\n}'
        pines[entidad] = locales
    siguiente = 2000
    objetos, redes, uniones = [], {}, defaultdict(list)
    coordenadas = {}
    def numero():
        nonlocal siguiente
        siguiente += 1
        return siguiente
    def objeto(clase, contenido):
        ident = numero()
        objetos.append(f'{clase} {ident}, 0, 0\n{{\n{contenido}\n}}')
        return ident
    def vertice(x, y):
        return objeto('VTX', f' COORD ({x},{y})')
    def punto(nombre, x, y):
        # Un cruce de la misma red es una union, no dos vertices superpuestos.
        clave = (nombre, x, y)
        if clave not in coordenadas:
            coordenadas[clave] = vertice(x, y)
        return coordenadas[clave]
    def red(nombre, ancho):
        if nombre not in redes:
            ident = objeto('NET ' + ('WIRE' if ancho == 1 else 'BUS'), f' VARIABLES\n {{\n #NAME="{nombre}"\n }}')
            redes[nombre] = (ident, ancho)
        return redes[nombre][0]
    def nombre_red(valor, ancho):
        m = re.fullmatch(r'(\w+)\((\d+)(?:\s+downto\s+(\d+))?\)', valor, re.I)
        if m:
            return f'{m[1]}({m[2]}:{m[3]})' if m[3] else f'{m[1]}({m[2]})'
        return valor if ancho == 1 else f'{valor}({ancho-1}:0)'
    def texto(x, y, contenido, padre=None):
        return objeto('TEXT', f' TEXT "{contenido}"\n RECT ({x},{y},{x+max(200,len(contenido)*16)},{y+30})\n ALIGN 4\n MARGINS (1,1)' + (f'\n PARENT {padre}' if padre else ''))
    for etiqueta, entidad, mapas in instancias:
        ox, oy = POSICIONES[etiqueta]
        vertices = []
        for j, (pid, puerto, direccion, ancho, x, y) in enumerate(pines[entidad]):
            valor = mapas[puerto]
            nombre = nombre_red(valor, ancho)
            red(nombre, ancho)
            v = punto(nombre, ox+x, oy+y)
            vertices.append(f'({pid},{v})')
            # Rieles fuera de las cajas: las rutas verticales no atraviesan modulos.
            rail = ox - 70 - j*8 if direccion == 'IN' else ox + 1170 + j*8
            uniones[nombre].append((v, ox+x, oy+y, rail))
        ident = objeto('INSTANCE', f' VARIABLES\n {{\n #COMPONENT="{entidad}"\n #LIBRARY="#default"\n #REFERENCE="{etiqueta}"\n #SYMBOL="{entidad}"\n }}\n COORD ({ox},{oy})\n VERTEXES ( '+', '.join(vertices)+' )')
        texto(ox, oy-65, '$#REFERENCE', ident)
        texto(ox, oy-30, '$#COMPONENT', ident)
    for j, nombre in enumerate(('clk', 'reset', 'programa_sel')):
        x, y = 150, 200+j*80
        red(nombre, 1)
        v = punto(nombre, x, y)
        uniones[nombre].append((v,x,y,250+j*10))
        ident = objeto('INSTANCE', f' VARIABLES\n {{\n #COMPONENT="Input"\n #LIBRARY="#terminals"\n #REFERENCE="{nombre}"\n #SYMBOL="Input"\n }}\n COORD ({x},{y})\n VERTEXES ( (2,{v}) )')
        texto(x, y-35, '$#REFERENCE', ident)
    # Reconocer slices como taps de su bus padre, no como fuentes independientes.
    taps = defaultdict(list)
    for nombre in redes:
        m = re.fullmatch(r'(\w+)\((\d+)(?::(\d+))?\)', nombre)
        if not m:
            continue
        base = m[1]
        padres = [n for n in redes if n.startswith(base+'(') and redes[n][1] > redes[nombre][1]]
        if padres:
            padre = max(padres, key=lambda n: redes[n][1])
            taps[padre].append(nombre)
    alturas = {n: 6100 + j*38 for j,n in enumerate(redes)}
    conectores = defaultdict(list)
    def segmento(nombre, a, c, taps_ids=(), rotulo=False):
        ident, ancho = redes[nombre]
        extra = ('\n BUSTAPS ( ' + ', '.join(map(str, taps_ids)) + ' )') if taps_ids else ''
        sid = objeto('WIRE' if ancho == 1 else 'BUS', f' NET {ident}\n VTX {a}, {c}' + extra + ('\n VARIABLES\n {\n #NAMED="1"\n }' if rotulo else ''))
        return sid
    for nombre, lista in uniones.items():
        for v,x,y,rail in lista:
            v1, v2 = punto(nombre,rail,y), punto(nombre,rail,alturas[nombre])
            segmento(nombre,v,v1)
            segmento(nombre,v1,v2)
            conectores[nombre].append((rail,v2))
    # Preparar taps antes de trazar las espinas de sus hijos.
    taps_puntos = defaultdict(list)
    for padre, hijos in taps.items():
        xs = [x for x,_ in conectores[padre]]
        minimo, maximo = min(xs), max(xs)
        for j,hijo in enumerate(hijos):
            x = minimo + (j+1)*(maximo-minimo)//(len(hijos)+1)
            v = punto(hijo,x,alturas[padre])
            taps_puntos[padre].append((x,v))
            rail = x+10+j*4
            v1, v2 = punto(hijo,rail,alturas[padre]), punto(hijo,rail,alturas[hijo])
            segmento(hijo,v,v1)
            segmento(hijo,v1,v2)
            conectores[hijo].append((rail,v2))
    for nombre, lista in conectores.items():
        lista[:] = sorted(set(lista))
        # Rieles distintos incluso para varios pines que comparten una red.
        for j, ((xa,a),(xc,c)) in enumerate(zip(lista,lista[1:])):
            ids = [v for x,v in taps_puntos[nombre] if xa <= x < xc or (j==len(lista)-2 and x==xc)]
            sid = segmento(nombre,a,c,ids,rotulo=(j==0))
            if j==0:
                texto(xa,alturas[nombre]-32,'$#NAME',sid)
    for x,etapa in ((500,'IF - Busqueda'),(3700,'ID - Decodificacion'),(6900,'EX - Ejecucion'),(10100,'MEM - RAM'),(13300,'WB - Escritura')):
        texto(x,80,etapa)
    for x,etapa in ((2100,'IF / ID'),(5300,'ID / EX'),(8500,'EX / MEM'),(11700,'MEM / WB')):
        texto(x,180,etapa)
    return 'SCHM0102\n\nHEADER\n{\n FREEID '+str(siguiente+1)+'\n VARIABLES\n {\n #ENTITY="ProcesadorSegmentado"\n #ARCHITECTURE="Estructural"\n #LANGUAGE="VHDL"\n TITLE="Procesador segmentado de cinco etapas"\n }\n' + '\n'.join(simbolos.values()) + '\n}\nPAGE ""\n{\n PAGEHEADER\n {\n PAGESIZE (15200,12000)\n MARGINS (100,100,100,100)\n RECT (0,0,15200,12000)\n }\n BODY\n {\n' + '\n'.join(objetos) + '\n }\n}\n'


if __name__ == '__main__':
    print(generar(), end='')
