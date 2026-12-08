"""Oráculo independiente y casos de aceptación del procesador segmentado."""
import subprocess
import sys

MASK = 0xFFFFFFFF
PROTEGIDOS = (0, 28, 29)


def exigir(condicion, mensaje):
    if not condicion:
        raise AssertionError(mensaje)


def signo(n, bits=32):
    return n - (1 << bits) if n & (1 << (bits - 1)) else n


def i(imm, rs1, f3, rd, opcode=0x13):
    return ((imm & 4095) << 20) | (rs1 << 15) | (f3 << 12) | (rd << 7) | opcode


def r(rs1, rs2, f3, rd, f7=0):
    return (f7 << 25) | (rs2 << 20) | (rs1 << 15) | (f3 << 12) | (rd << 7) | 0x33


def s(imm, rs1, rs2, f3=2):
    imm &= 4095
    return ((imm >> 5) << 25) | (rs2 << 20) | (rs1 << 15) | (f3 << 12) | ((imm & 31) << 7) | 0x23


def b(offset, rs1=0, rs2=0, f3=0):
    offset &= 8191
    return ((offset >> 12) << 31) | (((offset >> 5) & 63) << 25) | (rs2 << 20) | (rs1 << 15) | (f3 << 12) | (((offset >> 1) & 15) << 8) | (((offset >> 11) & 1) << 7) | 0x63


NOP, FIN = 0x13, 0x63


def decodificar(word):
    op, f3, f7 = word & 127, (word >> 12) & 7, word >> 25
    admitida = (
        (op == 0x33 and (f7 == 0 or (f7 == 32 and f3 in (0, 5))))
        or (op == 0x13 and (f3 not in (1, 5) or (f3 == 1 and f7 == 0) or (f3 == 5 and f7 in (0, 32))))
        or (op == 3 and f3 in (0, 1, 2, 4, 5))
        or (op == 0x23 and f3 in (0, 1, 2))
        or (op == 0x63 and f3 in (0, 1, 4, 5, 6, 7))
    )
    if not admitida:
        return None
    return dict(op=op, f3=f3, f7=f7, rd=(word >> 7) & 31,
                rs1=(word >> 15) & 31, rs2=(word >> 20) & 31,
                usa2=op in (0x33, 0x23, 0x63))


class Arquitectura:
    def __init__(self, regs=None, memoria=None):
        self.regs = list(regs) if regs is not None else [None] * 32
        self.regs[0], self.regs[28], self.regs[29] = 0, 0xDEADBEEF, 0xCAFEBABE
        self.ram = bytearray(4096) if memoria is None else bytearray(memoria)
        self.pc = 0

    def leer(self, reg):
        exigir(self.regs[reg] is not None, f'Lectura de x{reg} sin inicializar, PC={self.pc}')
        return self.regs[reg]

    def ejecutar(self, word):
        evento = dict(pc=self.pc, word=word, rd=0, we=0, store=0, load=0, taken=0, alu=0)
        self.pc = (self.pc + 4) & MASK
        d = decodificar(word)
        if d is None:
            return evento
        op, f3, f7, rd = (d[k] for k in ('op', 'f3', 'f7', 'rd'))
        a = self.leer(d['rs1'])
        segundo = self.leer(d['rs2']) if d['usa2'] else None
        imm = signo(word >> 20, 12)
        bb = segundo if d['usa2'] else imm & MASK
        evento.update(d, a=a, registro_b=segundo, rd=rd)
        if op in (0x33, 0x13):
            if f3 == 0:
                alu = a - bb if op == 0x33 and f7 == 32 else a + bb
            elif f3 == 1:
                alu = a << (bb & 31)
            elif f3 == 2:
                alu = int(signo(a) < signo(bb))
            elif f3 == 3:
                alu = int(a < bb)
            elif f3 == 4:
                alu = a ^ bb
            elif f3 == 5:
                alu = signo(a) >> (bb & 31) if f7 == 32 else a >> (bb & 31)
            elif f3 == 6:
                alu = a | bb
            else:
                alu = a & bb
            evento.update(alu=alu & MASK, we=1, dato=alu & MASK)
        elif op in (3, 0x23):
            if op == 0x23:
                imm = signo(((word >> 25) << 5) | ((word >> 7) & 31), 12)
            direccion = (a + imm) & MASK
            ancho = {0: 1, 1: 2, 2: 4, 4: 1, 5: 2}[f3]
            exigir(direccion <= 4096 - ancho, 'Dirección RAM del oráculo fuera de rango')
            evento.update(alu=direccion, direccion=direccion, ancho=ancho)
            if op == 0x23:
                self.ram[direccion:direccion + ancho] = segundo.to_bytes(4, 'little')[:ancho]
                evento.update(store=1, dato=segundo)
            else:
                valor = int.from_bytes(self.ram[direccion:direccion + ancho], 'little')
                if f3 < 4:
                    valor = signo(valor, ancho * 8) & MASK
                evento.update(load=1, we=1, dato=valor)
        else:
            offset = signo(((word >> 31) << 12) | (((word >> 7) & 1) << 11) | (((word >> 25) & 63) << 5) | (((word >> 8) & 15) << 1), 13)
            condiciones = {0: a == bb, 1: a != bb, 4: signo(a) < signo(bb), 5: signo(a) >= signo(bb), 6: a < bb, 7: a >= bb}
            tomada = condiciones[f3]
            alu = int(a == bb) if f3 in (0, 1) else int(signo(a) < signo(bb)) if f3 in (4, 5) else int(a < bb)
            evento.update(taken=int(tomada), alu=alu, offset=offset)
            if tomada:
                self.pc = (evento['pc'] + offset) & MASK
        if evento['we'] and rd not in PROTEGIDOS:
            self.regs[rd] = evento['dato']
        evento['next_pc'] = self.pc
        return evento


def comprobar_traza(path, imagenes, frames, programa=0, cambio=False, interrumpir=False):
    prefijo = 'bancopruebasprocesador.uut.'

    def valor(frame, nombre):
        candidates = [v for k, v in frame.items() if k == prefijo + nombre or k.startswith(prefijo + nombre + '[')]
        exigir(len(candidates) == 1, f'Señal ausente/ambigua: {nombre}')
        exigir(set(candidates[0]) <= {'0', '1'}, f'Señal indeterminada {nombre}={candidates[0]}')
        return int(candidates[0], 2)

    modelo, comprometido = Arquitectura(), Arquitectura()
    en_mem, en_wb, anterior = None, None, None
    pausa_total = 0
    ciclos = 0
    ciclos_stores = []
    resultados, stores, cargas, ramas, escrituras = [], [], [], set(), []
    terminales = 0
    activo = programa
    reset_anterior = 1

    def cerrar(parcial=False):
        if not parcial:
            exigir(terminales >= 5, 'No se alcanzó repetidamente la rama terminal')
        return dict(programa=activo, pausas=pausa_total, ciclos=ciclos, stores=list(stores),
                    cargas=list(cargas), ramas=sorted(ramas), escrituras=list(escrituras),
                    registros=list(comprometido.regs), ram=comprometido.ram.hex(),
                    ciclos_stores=list(ciclos_stores), terminales=terminales)

    for _, actual in frames(path):
        if 'bancopruebasprocesador.reset' not in actual:
            anterior = actual
            continue
        reset = int(actual['bancopruebasprocesador.reset'], 2)
        if reset:
            exigir(valor(actual, 'pc_if') == 0, 'Reset no reinicia PC')
            for nombre in ('valida_id', 'valida_ex', 'valida_mem', 'valida_wb', 'escribir_registro', 'escribir_memoria', 'leer_memoria'):
                exigir(valor(actual, nombre) == 0, f'Reset no inhibe {nombre}')
            if not reset_anterior:
                resultados.append(cerrar(parcial=interrumpir))
                modelo = Arquitectura(comprometido.regs, comprometido.ram)
                en_mem = en_wb = None
                pausa_total = ciclos = terminales = 0
                stores, cargas, ramas, escrituras = [], [], set(), []
                ciclos_stores = []
        elif reset_anterior:
            activo = int(actual['bancopruebasprocesador.programa_sel'], 2) if cambio else programa
        if anterior and not reset and anterior.get('bancopruebasprocesador.clk') == '0' and actual.get('bancopruebasprocesador.clk') == '1':
            ciclos += 1
            get = lambda n: valor(anterior, n)
            post = lambda n: valor(actual, n)
            exigir(get('valida_mem') == int(en_mem is not None), 'Validez MEM fuera de orden')
            exigir(get('valida_wb') == int(en_wb is not None), 'Validez WB fuera de orden')
            exigir(get('escribir_memoria') == int(bool(en_mem and en_mem['store'])), 'Store espurio o perdido')
            exigir(get('leer_memoria') == int(bool(en_mem and en_mem['load'])), 'Load espurio o perdido')
            exigir(get('escribir_registro') == int(bool(en_wb and en_wb['we'])), 'WB espurio o perdido')
            if en_mem and (en_mem['store'] or en_mem['load']):
                e = en_mem
                exigir(get('resultado_mem') == e['direccion'], f'Dirección MEM PC={e["pc"]}')
                exigir(get('funct3_mem') == e['f3'], 'Ancho MEM incorrecto')
                if e['store']:
                    exigir(get('dato_almacenar_mem') == e['dato'], 'Forwarding de dato store incorrecto')
                    comprometido.ram[e['direccion']:e['direccion'] + e['ancho']] = e['dato'].to_bytes(4, 'little')[:e['ancho']]
                    stores.append((e['direccion'], e['dato'], e['ancho']))
                    ciclos_stores.append(ciclos)
                else:
                    exigir(get('dato_memoria_mem') == e['dato'], f'Lectura física RAM PC={e["pc"]}')
                    cargas.append((e['direccion'], e['dato']))
            if en_wb and en_wb['we']:
                e = en_wb
                exigir(get('rd_wb') == e['rd'] and get('dato_escritura_wb') == e['dato'], f'WB PC={e["pc"]}')
                escrituras.append((e['rd'], e['dato']))
                if e['rd'] not in PROTEGIDOS:
                    comprometido.regs[e['rd']] = e['dato']
            evento = None
            if get('valida_ex'):
                exigir(get('pc_ex') == modelo.pc, f'Orden EX: PC real {get("pc_ex")} esperado {modelo.pc}')
                imagen = imagenes[activo] if cambio else imagenes[0]
                word = imagen[modelo.pc // 4] if modelo.pc // 4 < len(imagen) else NOP
                evento = modelo.ejecutar(word)
                exigir(get('resultado_ex') == evento['alu'], f'ALU PC={evento["pc"]}: {get("resultado_ex"):08X} != {evento["alu"]:08X}')
                if 'a' in evento:
                    exigir(get('op1_reenviado') == evento['a'], f'Forwarding rs1 PC={evento["pc"]}')
                    if evento['usa2']:
                        exigir(get('op2_reenviado') == evento['registro_b'], f'Forwarding rs2 PC={evento["pc"]}')
                if evento.get('op') == 0x63:
                    ramas.add((evento['f3'], bool(evento['taken'])))
                    if evento['taken'] and evento['next_pc'] == evento['pc']:
                        terminales += 1
                exigir(get('we_ex') == evento['we'] and get('mem_rd_ex') == evento['load'], 'Control EX no corresponde a instrucción')
            consumidor = decodificar(get('instruccion_id')) if get('valida_id') else None
            pausa = bool(evento and evento['load'] and evento['rd'] not in PROTEGIDOS and consumidor and
                         (consumidor['rs1'] == evento['rd'] or (consumidor['usa2'] and consumidor['rs2'] == evento['rd'])))
            exigir(get('pausa') == int(pausa), 'Detección de carga-uso incorrecta')
            pausa_total += pausa
            tomada = bool(evento and evento['taken'])
            exigir(get('salto_tomado') == int(tomada), 'Decisión de salto incorrecta')
            pc = evento['next_pc'] if tomada else get('pc_if') if pausa else (get('pc_if') + 4) & MASK
            exigir(post('pc_if') == pc, 'Actualización PC incorrecta')
            if tomada:
                exigir(post('valida_id') == 0 and post('valida_ex') == 0, 'Salto no descarta las dos jóvenes')
            elif pausa:
                for n in ('pc_id', 'instruccion_id', 'valida_id'):
                    exigir(post(n) == get(n), f'Pausa no retiene {n}')
                exigir(post('valida_ex') == 0, 'Pausa no inserta burbuja')
            else:
                exigir(post('pc_id') == get('pc_if') and post('instruccion_id') == get('instruccion_if'), 'IF/ID no registra fetch')
            en_wb, en_mem = en_mem, evento
        anterior, reset_anterior = actual, reset
    resultados.append(cerrar())
    exigir(len(resultados) == (2 if cambio or interrumpir else 1), 'Número de reinicios incorrecto')
    return resultados


def casos_dirigidos():
    base = [i(256, 0, 0, 8), i(42, 0, 0, 1), s(0, 8, 1), i(3, 0, 0, 15)]
    casos = []

    def agregar(nombre, programa, regs, memoria, pausas=0):
        # Leer fuera de forwarding/WB->ID prueba el banco fisico, no su bus WB.
        auditoria = [NOP] * 4 + [s(1536 + 4 * rd, 0, rd) for rd in regs]
        memoria = {**memoria, **{1536 + 4 * rd: val for rd, val in regs.items()}}
        casos.append(dict(nombre=nombre, palabras=programa + auditoria + [FIN], regs=regs, memoria=memoria, pausas=pausas))

    agregar('add_sub', [i(9, 0, 0, 11), i(4, 0, 0, 12), i(3, 0, 0, 15), r(11, 12, 0, 10), r(10, 15, 0, 14, 32), s(256, 0, 14)], {14: 10}, {256: 10})
    agregar('dos_productores', [i(9, 0, 0, 11), i(4, 0, 0, 12), r(11, 12, 0, 10), i(3, 0, 0, 15), r(10, 15, 0, 14, 32)], {14: 10}, {})
    agregar('prioridad', [i(5, 0, 0, 1), i(7, 1, 0, 1), r(1, 1, 0, 2)], {1: 12, 2: 24}, {})
    agregar('store_base_dato', [i(256, 0, 0, 1), i(42, 0, 0, 2), s(0, 1, 2)], {}, {256: 42})
    agregar('carga_rs1', base + [i(0, 8, 2, 10, 3), r(10, 15, 0, 14, 32)], {14: 39}, {}, 1)
    agregar('carga_rs2', base + [i(0, 8, 2, 10, 3), r(15, 10, 0, 14, 32)], {14: (-39) & MASK}, {}, 1)
    agregar('carga_store_dato', base + [i(0, 8, 2, 10, 3), s(4, 8, 10)], {}, {260: 42}, 1)
    agregar('carga_store_base', [i(256, 0, 0, 1), s(0, 0, 1), i(42, 0, 0, 2), i(0, 0, 2, 8, 3), s(0, 8, 2)], {}, {256: 42}, 1)
    agregar('carga_salto', base + [i(42, 0, 0, 15), i(0, 8, 2, 10, 3), b(12, 10, 15), s(8, 8, 15), i(99, 0, 0, 14), i(7, 0, 0, 14), s(12, 8, 14)], {14: 7}, {264: 0, 268: 7}, 1)
    agregar('inmediato_no_rs2', base + [i(0, 8, 2, 10, 3), i(10, 0, 0, 14)], {14: 10}, {})
    for n, word in enumerate((0xFFFFFFFF, 0x02B50533, 0x02051513, 0x00B54023)):
        agregar('codificacion_invalida_' + str(n), base + [i(0, 8, 2, 10, 3), word, i(7, 0, 0, 14)], {10: 42, 14: 7}, {256: 42})
    agregar('wb_id', [i(42, 0, 0, 1), NOP, NOP, r(1, 1, 0, 2)], {2: 84}, {})
    proteger = [i(256, 0, 0, 8), i(42, 0, 0, 1), s(0, 8, 1)]
    for rd, destino in ((0, 3), (28, 4), (29, 5)):
        proteger += [i(7, 0, 0, rd), r(rd, 0, 0, destino), i(0, 8, 2, rd, 3), r(0, rd, 0, destino), s(4 * destino, 8, destino)]
    agregar('registros_protegidos', proteger, {3: 0, 4: 0xDEADBEEF, 5: 0xCAFEBABE}, {268: 0, 272: 0xDEADBEEF, 276: 0xCAFEBABE})
    for rd, destino in ((0, 3), (28, 4), (29, 5)):
        agregar('protegido_wb_id_' + str(rd), [i(7, 0, 0, rd), NOP, NOP, r(rd, rd, 0, destino)], {destino: (2 * {0: 0, 28: 0xDEADBEEF, 29: 0xCAFEBABE}[rd]) & MASK}, {})
    agregar('salto_tomado', [i(1, 0, 0, 1), b(12, 1, 1), s(256, 0, 1), i(99, 0, 0, 2), i(7, 0, 0, 2), s(260, 0, 2)], {2: 7}, {256: 0, 260: 7})
    agregar('salto_no_tomado', [i(1, 0, 0, 1), b(8, 1, 0), i(7, 0, 0, 2), s(256, 0, 2)], {2: 7}, {256: 7})
    # Todos los funct3 R e I y ambas variantes de ADD/SUB y SRL/SRA.
    ops = [i(-16, 0, 0, 1), i(3, 0, 0, 2)]
    for f3, f7 in [(n, 0) for n in range(8)] + [(0, 32), (5, 32)]:
        ops += [r(1, 2, f3, 3, f7), s(512, 0, 3)]
    for f3, imm in [(0, -5), (1, 3), (2, -5), (3, -5), (4, -5), (5, 3), (5, 1027), (6, -5), (7, -5)]:
        ops += [i(imm, 1, f3, 3), s(516, 0, 3)]
    agregar('operaciones_r_i', ops, {}, {})
    ramas = [i(-1, 0, 0, 1), i(1, 0, 0, 2)]
    for f3, pares in ((0, [(1, 1), (1, 2)]), (1, [(1, 1), (1, 2)]), (4, [(1, 2), (2, 1)]), (5, [(1, 2), (2, 1)]), (6, [(1, 2), (2, 1)]), (7, [(1, 2), (2, 1)])):
        for rs1, rs2 in pares:
            ramas += [b(8, rs1, rs2, f3), i(1, 0, 0, 4), i(2, 0, 0, 4)]
    agregar('doce_ramas', ramas, {4: 2}, {})
    subwords = [i(520, 0, 0, 8), i(-1, 0, 0, 1), s(-4, 8, 1)]
    for f3, rd in ((0, 3), (4, 4), (1, 5), (5, 6), (2, 7)):
        subwords += [i(-4, 8, f3, rd, 3)]
    subwords += [i(127, 0, 0, 1), s(-4, 8, 1, 0), s(-2, 8, 1, 1), i(-4, 8, 2, 9, 3)]
    agregar('subpalabras', subwords, {3: MASK, 4: 255, 5: MASK, 6: 65535, 7: MASK, 9: 0x007FFF7F}, {516: 0x007FFF7F})
    return casos


def aceptar(root, tool, env, common, run, frames, fibonacci, collatz, mathematical):
    work = root / 'simulacion/work'
    selector = root / 'simulacion/seleccionar_programa.py'
    conversor = root / 'simulacion/convertir_bin_a_hex.py'
    informes = {}

    def comando(args, esperado=0):
        resultado = subprocess.run([sys.executable] + list(map(str, args)), cwd=work, text=True, capture_output=True)
        exigir((resultado.returncode == 0) == (esperado == 0), resultado.stdout + resultado.stderr)
        return resultado

    def seleccionar(path=None):
        comando([selector, path if path is not None else '--rom', '--directorio-simulacion', work])

    def ejecutar(nombre, imagenes, programa=0, cambio=False, interrupcion=False, limite='2us'):
        trace = work / (nombre + '.vcd')
        run(tool, env, ['-r'] + common + ['BancoPruebasProcesador', '-gprograma=' + str(programa), '-gcambiar=' + str(cambio).lower(), '-greiniciar_en_vuelo=' + str(interrupcion).lower(), '--assert-level=error', '--stop-time=' + limite, '--vcd=' + str(trace)])
        res = comprobar_traza(trace, imagenes, frames, programa, cambio, interrupcion)
        informes[nombre] = res
        return res

    seleccionar()
    for n, words in enumerate((fibonacci, collatz)):
        resultado = ejecutar(('fibonacci', 'collatz')[n], [words], n, limite='40us')[0]
        esperado = mathematical(n)
        exigir(resultado['stores'] == [(4 * j, val, 4) for j, val in enumerate(esperado)], 'Secuencia original completa RAM')
        exigir(resultado['pausas'] == 0, 'ROM original no contiene riesgos carga-uso')
    cambio = ejecutar('cambio_rom', [fibonacci, collatz], cambio=True, limite='85us')
    exigir([len(x['stores']) for x in cambio] == [30, 112], 'Cambio ROM bajo reset')
    for caso in casos_dirigidos():
        path = work / (caso['nombre'] + '.hex')
        path.write_text(''.join(f'{word:08X}\n' for word in caso['palabras']))
        seleccionar(path)
        resultado = ejecutar(caso['nombre'], [caso['palabras']])[0]
        exigir(resultado['pausas'] == caso['pausas'], caso['nombre'] + ': número de pausas')
        if caso['nombre'] == 'store_base_dato':
            exigir(resultado['ciclos_stores'] == [6], 'Store debe llegar a MEM en C6 sin pausas')
        for rd, val in caso['regs'].items():
            exigir(resultado['registros'][rd] == val, caso['nombre'] + f': x{rd}')
        ram = bytes.fromhex(resultado['ram'])
        for addr, val in caso['memoria'].items():
            exigir(int.from_bytes(ram[addr:addr + 4], 'little') == val, caso['nombre'] + f': RAM[{addr}]')
        if caso['nombre'] == 'doce_ramas':
            exigir(set(map(tuple, resultado['ramas'])) >= {(f, t) for f in (0, 1, 4, 5, 6, 7) for t in (False, True)}, 'Faltan decisiones de ramas')
        if caso['nombre'] == 'salto_tomado':
            exigir((2, 99) not in resultado['escrituras'] and all(e[0] != 256 for e in resultado['stores']), 'Efecto de instrucción descartada')
    # Readback de todas las palabras físicas. No se alteran las ROM de producción.
    for n, words in enumerate((fibonacci, collatz)):
        esperado = mathematical(n)
        auditoria = words[:-1] + [NOP] + [i(4 * j, 0, 2, 20, 3) for j in range(len(esperado))] + [FIN]
        path = work / f'auditoria_{n}.hex'
        path.write_text(''.join(f'{w:08X}\n' for w in auditoria))
        seleccionar(path)
        res = ejecutar('lectura_ram_' + str(n), [auditoria], limite='40us')[0]
        exigir(res['cargas'] == [(4 * j, val) for j, val in enumerate(esperado)], 'Readback físico incompleto')
    # Mismo diseño compilado: entre estas dos invocaciones solo cambia selección.
    for val in (42, 84):
        path = root / f'simulacion/programas/Demo{val}.hex'
        seleccionar(path)
        words = [int(line, 16) for line in path.read_text().splitlines()]
        res = ejecutar('demo_' + str(val), [words])[0]
        exigir(res['stores'] == [(256, val, 4), (260, val, 4)] and res['cargas'] == [(256, val)], 'Demo: RAM y lectura fisica de x3 tras WB')
        exigir(res['registros'][3] == val and res['pausas'] == 0, 'Demo: WB o pausas')
    largo = [b(1024)] + [NOP] * 255 + [int(x, 16) for x in (root / 'simulacion/programas/Demo42.hex').read_text().splitlines()]
    path = work / 'salto_mas_alla_de_rom.hex'
    path.write_text(''.join(f'{w:08X}\n' for w in largo))
    seleccionar(path)
    exigir(ejecutar('programa_largo', [largo])[0]['cargas'] == [(256, 42)], 'ROM interna interfiere con programa externo')
    extremo = [b(4092)] + [NOP] * 1022 + [FIN]
    path = work / 'ultima_palabra.hex'
    path.write_text(''.join(f'{w:08X}\n' for w in extremo))
    seleccionar(path)
    exigir(ejecutar('ultima_palabra', [extremo])[0]['terminales'] >= 5, 'Fetch especulativo aborta rama terminal valida')
    for nombre, words, diagnostico in [
        ('salto_no_alineado', [b(2)], 'direccion no alineada'),
        ('caida_fuera_de_rom', [b(4092)] + [NOP] * 1023, 'direccion fuera de rango'),
    ]:
        path = work / (nombre + '.hex')
        path.write_text(''.join(f'{w:08X}\n' for w in words))
        seleccionar(path)
        run(tool, env, ['-r'] + common + ['BancoPruebasProcesador', '--assert-level=error', '--stop-time=2us'], diagnostico)
    reinicio = [i(256, 0, 2, 4, 3), b(12, 4, 0), s(264, 0, 2), i(264, 0, 2, 5, 3), i(3, 0, 0, 2), i(7, 0, 0, 1), s(256, 0, 1), i(99, 0, 0, 2), s(260, 0, 2), FIN]
    path = work / 'reset_en_vuelo.hex'
    path.write_text(''.join(f'{w:08X}\n' for w in reinicio))
    seleccionar(path)
    res = ejecutar('reset_en_vuelo', [reinicio], interrupcion=True)
    exigir(res[0]['registros'][2] == 3 and res[0]['stores'] == [(256, 7, 4)], 'Reset no cancela escrituras pendientes')
    exigir(res[0]['cargas'] == [(256, 0)] and res[1]['cargas'] == [(256, 7), (264, 3)], 'RAM o registros no conservan contenido al reset')
    convertir = work / 'entrada.bin'
    convertir.write_bytes(bytes.fromhex('930000101301A002'))
    salida = work / 'convertido.hex'
    comando([conversor, convertir, salida])
    exigir(salida.read_text() == '10000093\n02A00113\n', 'Conversión little-endian')
    for contenido in (b'', b'\x01\x02\x03'):
        convertir.write_bytes(contenido)
        comando([conversor, convertir, salida], esperado=1)
        exigir(salida.read_text() == '10000093\n02A00113\n', 'Error de conversión destruye salida')
    seleccion = work / 'programa_seleccionado.txt'
    previa = seleccion.read_bytes()
    comando([selector, work / 'no_existe.hex', '--directorio-simulacion', work], esperado=1)
    exigir(seleccion.read_bytes() == previa, 'Selector destruye selección ante error')
    fixture = work / 'instrucciones con espacios.hex'
    fixture.write_bytes(b' \t10000093\r\n\r\n02a00113 \t\r\n')
    seleccionar(fixture)
    def memoria(modo=0, diagnostico=None):
        return run(tool, env, ['-r'] + common + ['BancoPruebasMemoriaPrograma', '-gmodo=' + str(modo), '--assert-level=error', '--stop-time=20ns'], diagnostico)
    exigir('MEMORIA PROGRAMA OK' in memoria(), 'Carga válida no se comprobó')
    memoria(1, 'direccion no alineada')
    memoria(2, 'direccion fuera de rango')
    exigir('MEMORIA PROGRAMA OK' in memoria(3), 'Fetch X no se comprobó')
    negativos = [(b'', 'archivo vacio'), (b'1234567\n', 'ocho digitos'), (b'123456789\n', 'ocho digitos'), (b'0000000G\n', 'hexadecimal invalido'), (b'0x00000013\n', 'ocho digitos'), ((b'00000013\n' * 1025), 'demasiadas instrucciones')]
    for contenido, diagnostico in negativos:
        fixture.write_bytes(contenido)
        memoria(diagnostico=diagnostico)
    seleccion.write_text(str(work / 'no_existe.hex') + '\n')
    memoria(diagnostico='no se puede abrir')
    seleccion.write_text('uno.hex\ndos.hex\n')
    memoria(diagnostico='varias rutas')
    # Restaurar explícitamente modalidad interna; comprobar también config ausente.
    seleccionar()
    ejecutar('rom_restaurada', [fibonacci], limite='40us')
    seleccion.unlink()
    ejecutar('seleccion_ausente', [fibonacci], limite='40us')
    return informes
