#!/usr/bin/env python3
"""Portable VHDL-93 proof; all generated artifacts stay in sim/work.

Run: python3 'Mi equipo/processor/sim/verificar.py'
Use --red for the test-first compile gate (no schematic/model prerequisite).
GHDL simulation/static topology checks are not native Active-HDL validation.
"""
from __future__ import annotations
import argparse
import html
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[1]
SIM = ROOT / 'sim'
WORK = SIM / 'work'
MASK = (1 << 32) - 1
FIB = [int(x,16) for x in '00000513 00100593 01E00293 00000393 00000413 00400493 00A42023 00B50633 00B00533 00C005B3 00940433 00138393 FE53C4E3 00000063'.split()]
COL = [int(x,16) for x in '01B00513 00100293 00000413 00A42023 02550463 00157313 00030A63 00A505B3 00A58533 00150513 00000463 00155513 00440413 FC000CE3 00000063'.split()]
SOURCES = ['alu.vhd','bancoderegistros.vhd','control.vhd','memoriadatos.vhd','mux32.vhd','concatenador.vhd','signExtension.vhd','contadorprograma.vhd','generadorinmediato.vhd','mux5.vhd','muxsalto.vhd','sumadorpc.vhd','moduloMemoriaFibonacci.vhd','moduloMemoriaCollatz.vhd']

def require(condition, message):
    if not condition:
        raise AssertionError(message)

def ghdl_tool():
    selected = shutil.which('ghdl') or os.environ.get('GHDL')
    if not selected:
        for candidate in [ROOT/'.verification/tools/usr/bin/ghdl-mcode', ROOT/'.verification/usr/bin/ghdl-mcode']:
            if candidate.is_file():
                selected = str(candidate)
                break
    require(selected, 'GHDL not found: install on PATH, set GHDL, or provision .verification/usr/bin/ghdl-mcode')
    selected = str(Path(selected).resolve())
    env = os.environ.copy()
    distribution = Path(selected).parent.parent
    prefix = distribution/'lib/ghdl/mcode/vhdl'
    if prefix.is_dir():
        env['GHDL_PREFIX'] = str(prefix)
        lib = str(distribution/'lib/x86_64-linux-gnu')
        env['LD_LIBRARY_PATH'] = lib + (':' + env['LD_LIBRARY_PATH'] if env.get('LD_LIBRARY_PATH') else '')
    return selected, env

def run_tool(tool, env, args, expected=None):
    command = [tool] + args
    result = subprocess.run(command, cwd=WORK, env=env, text=True, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
    with (WORK/'comandos.log').open('a') as log:
        log.write('$ ' + ' '.join(command) + '\n' + result.stdout + '\n')
    if expected is not None:
        require(result.returncode != 0 and expected in result.stdout, 'Expected ROM diagnostic absent: '+ result.stdout)
    else:
        require(result.returncode == 0, 'GHDL failed:\n' + result.stdout)
    return result.stdout

def signed(value, bits=32):
    return value - (1 << bits) if value & (1 << (bits-1)) else value

def mathematical(program):
    if program == 0:
        result, a, b = [], 0, 1
        for _ in range(30):
            result.append(a)
            a, b = b, a+b
        return result
    result, n = [27], 27
    while n != 1:
        n = 3*n+1 if n % 2 else n//2
        result.append(n)
    require(len(result) == 112, 'Independent Collatz length')
    return result

def vcd_frames(path):
    """Yield settled frames; edge checks use previous settled, not new combinational PC."""
    scopes, identifiers, state = [], {}, {}
    time, changes, scale = 0, {}, None
    with path.open() as stream:
        for raw in stream:
            line = raw.strip()
            if line.startswith('$scope'):
                scopes.append(line.split()[2])
            elif line.startswith('$upscope'):
                scopes.pop()
            elif line.startswith('$var'):
                parts = line.split()
                identifiers.setdefault(parts[3], []).append('.'.join(scopes+[parts[4]]).lower())
            elif line.startswith('$timescale'):
                content = line.removeprefix('$timescale').replace('$end','').strip()
                if not content:
                    content = next(stream).strip()
                match = re.search(r'(\d+)\s*(fs|ps|ns|us|ms|s)', content)
                require(match is not None, 'VCD timescale missing')
                scale = int(match[1])*{'fs':1e-6,'ps':1e-3,'ns':1,'us':1000,'ms':1e6,'s':1e9}[match[2]]
            elif line.startswith('#'):
                for identifier, value in changes.items():
                    for name in identifiers.get(identifier, []):
                        state[name] = value
                yield time, dict(state)
                time, changes = int(line[1:]), {}
            elif line and line[0].lower() in '01xz':
                changes[line[1:]] = line[0].lower()
            elif line and line[0].lower() == 'b':
                value, identifier = line[1:].split()
                changes[identifier] = value.lower()
        for identifier, value in changes.items():
            for name in identifiers.get(identifier, []):
                state[name] = value
        yield time, dict(state)
    require(scale is not None, 'No VCD timescale')

def trace_value(frame, name, numeric=True):
    path = 'tb_top.uut.'+name
    values = [value for key, value in frame.items() if key == path or key.startswith(path+'[')]
    require(len(values)==1, 'Missing/ambiguous stable observation '+name)
    value = values[0]
    if not numeric:
        return value
    require(set(value) <= {'0','1'}, 'Unknown value read at '+name+': '+value)
    return int(value,2)

class Architecture:
    def __init__(self, memory=None, registers=None):
        self.pc = 0
        self.regs = list(registers) if registers is not None else [None]*32
        self.regs[0] = 0
        self.regs[28], self.regs[29] = 0xDEADBEEF, 0xCAFEBABE
        self.memory = bytearray(4096) if memory is None else memory
        self.stores, self.writes, self.loads, self.branches = [], 0, 0, set()

    def read(self, number):
        require(self.regs[number] is not None, 'Model read uninitialized x'+str(number))
        return self.regs[number]

    def retire(self, frame, rom):
        get = lambda name: trace_value(frame, name)
        require(get('pc_actual')==self.pc, f'PC pre-edge actual/model at {self.pc}')
        require(self.pc%4==0 and 0<=self.pc<=1020, 'Model ROM address')
        instruction = rom[self.pc//4] if self.pc//4<len(rom) else 0x13
        require(get('instruccion')==instruction, f'ROM selection/word PC={self.pc}')
        opcode, rd, f3 = instruction&127, (instruction>>7)&31, (instruction>>12)&7
        rs1, rs2, f7 = (instruction>>15)&31, (instruction>>20)&31, instruction>>25
        a = self.read(rs1)
        require(get('op1')==a, f'rs1 x{rs1} at PC={self.pc}')
        we, store, load, write, alu, next_pc, taken = False, False, False, None, 0, (self.pc+4)&MASK, False
        imm = signed(instruction>>20,12)
        if opcode in (0x33,0x63,0x23):
            b = self.read(rs2)
            require(get('op2')==b, f'rs2 x{rs2} at PC={self.pc}')
        else:
            b = imm & MASK
        if opcode in (0x33,0x13):
            we = True
            if f3==0:
                alu = a-b if opcode==0x33 and f7==0x20 else a+b
            elif f3==1: alu = a << (b&31)
            elif f3==2: alu = int(signed(a)<signed(b))
            elif f3==3: alu = int(a<b)
            elif f3==4: alu = a^b
            elif f3==5: alu = signed(a)>>(b&31) if f7==0x20 else a>>(b&31)
            elif f3==6: alu = a|b
            elif f3==7: alu = a&b
            write = alu & MASK
        elif opcode in (0x03,0x23):
            store, load = opcode==0x23, opcode==0x03
            if store: imm = signed(((instruction>>25)<<5)|((instruction>>7)&31),12)
            alu = (a+imm)&MASK
            width = {0:1,1:2,2:4,4:1,5:2}.get(f3)
            require(width is not None and 0<=alu<=4096-width, 'Model data memory address')
            if store:
                self.memory[alu:alu+width] = (b&MASK).to_bytes(4,'little')[:width]
                self.stores.append((alu,b&MASK,width))
            else:
                value = int.from_bytes(self.memory[alu:alu+width],'little')
                write = (signed(value,width*8) if f3<4 else value)&MASK
                require(get('dato_memoria')==write, f'Memory read value at {alu}')
                we = True
                self.loads += 1
        elif opcode==0x63:
            offset = signed(((instruction>>31)<<12)|(((instruction>>7)&1)<<11)|(((instruction>>25)&63)<<5)|(((instruction>>8)&15)<<1),13)
            conditions = {0:a==b,1:a!=b,4:signed(a)<signed(b),5:signed(a)>=signed(b),6:a<b,7:a>=b}
            require(f3 in conditions, 'Unsupported model branch')
            taken = conditions[f3]
            alu = int(a==b) if f3 in (0,1) else int(signed(a)<signed(b)) if f3 in (4,5) else int(a<b)
            require(get('desplazamiento')==offset&MASK, 'B immediate architectural offset')
            if taken: next_pc=(self.pc+offset)&MASK
            self.branches.add((f3,taken))
        else:
            raise AssertionError(f'Unsupported instruction {instruction:08x}')
        require(get('we')==int(we), f'Register enable PC={self.pc}')
        require(get('wem')==int(store), f'Memory write enable PC={self.pc}')
        require(get('mem_rd')==int(load), f'Memory read enable PC={self.pc}')
        require(get('alu_src')==int(opcode in (0x33,0x63)), 'ALU operand source selector')
        require(get('alu2reg')==int(opcode in (0x33,0x13)), 'Writeback source selector')
        require(get('imm_rd')==int(opcode in (0x23,0x63)), 'I/S immediate selector')
        require(get('branch')==int(opcode==0x63), 'Branch enable')
        require(get('br_neg')==int(opcode==0x63 and f3 in (1,5,7)), 'Branch inversion selector')
        if opcode in (0x13,0x03,0x23):
            require(get('inmediato')==imm&MASK, 'I/S signed immediate')
            require(get('operando_b')==imm&MASK, 'Immediate ALU operand')
        else:
            require(get('operando_b')==b, 'Register ALU operand')
        require(get('resultado')==alu&MASK, f'ALU PC={self.pc}')
        require(get('salto_tomado')==int(taken), f'Branch condition PC={self.pc}')
        require(get('pc_siguiente')==next_pc, f'PC next combinational PC={self.pc}')
        if we:
            require(get('u5.ad')==rd and get('dato_escritura')==write, f'Register write x{rd} PC={self.pc}')
            self.writes += 1
            if rd: self.regs[rd]=write
        self.pc = next_pc

def check_trace(path, program, switch=False, fixture=None):
    model = Architecture()
    roms = (FIB,COL) if fixture is None else fixture
    endpoint = (52,56) if fixture is None else (12,(len(fixture[1])-1)*4)
    summaries, terminal, retired = [], 0, 0
    previous = None
    old_reset = 1
    active_program = program
    def finish():
        require(terminal>=5, 'At least five stable terminal cycles required')
        require(model.pc==endpoint[active_program], 'Terminal PC')
        if fixture is None:
            expected = mathematical(active_program)
            require(model.stores==[(4*i,value,4) for i,value in enumerate(expected)], 'Every mathematical sequence store/address/count')
            final = {7:30,8:120,10:832040,11:1346269} if active_program==0 else {8:444,10:1}
            require(all(model.regs[r]==v for r,v in final.items()), 'Final architectural registers')
        summaries.append({'program':active_program,'retired':retired,'register_writes':model.writes,'stores':len(model.stores),'loads':model.loads,'endpoint_pc':model.pc,'stable_terminal_cycles':terminal,'branches':sorted(model.branches)})
    for _, frame in vcd_frames(path):
        if 'tb_top.clk' not in frame or 'tb_top.reset' not in frame:
            previous=frame
            continue
        reset = int(frame['tb_top.reset'],2)
        if reset:
            require(trace_value(frame,'we')==0 and trace_value(frame,'wem')==0, 'Reset must suppress register/memory writes')
            require(trace_value(frame,'pc_actual')==0, 'Async PC reset')
            selected = int(frame['tb_top.programa_sel'],2)
            require(trace_value(frame,'instruccion')==roms[selected][0], 'ROM selection during reset')
        if reset and not old_reset:
            finish()
            model = Architecture(model.memory,model.regs)
            terminal, retired = 0, 0
        if not reset and old_reset:
            active_program=int(frame['tb_top.programa_sel'],2)
        if previous and previous.get('tb_top.clk')=='0' and frame['tb_top.clk']=='1' and not reset:
            before=trace_value(previous,'pc_actual')
            for index,name in enumerate(('instruccion_fibonacci','instruccion_collatz')):
                words=roms[index]
                word=words[before//4] if before//4<len(words) else 0x13
                require(trace_value(previous,name)==word, 'Both ROMs must remain connected at full PC')
            model.retire(previous,roms[active_program])
            require(trace_value(frame,'pc_actual')==model.pc, 'Post-edge registered PC differs from interpreter')
            retired += 1
            terminal = terminal+1 if before==model.pc==endpoint[active_program] else 0
        previous, old_reset = frame, reset
    finish()
    require(len(summaries)==(2 if switch else 1), 'Reset/switch execution count')
    if fixture is not None:
        require(model.loads>=1 and model.regs[3]==57, 'RAM survives reset and program switching')
        require(model.branches >= {(kind,outcome) for kind in (0,1,4,5,6,7) for outcome in (False,True)}, 'Fixture all six branches taken and not taken')
    return {'trace':path.name,'runs':summaries}

def encode_i(immediate, rs1, f3, rd, opcode=0x13):
    return ((immediate&4095)<<20)|(rs1<<15)|(f3<<12)|(rd<<7)|opcode

def encode_s(immediate, rs1, rs2, f3=2):
    immediate &= 4095
    return ((immediate>>5)<<25)|(rs2<<20)|(rs1<<15)|(f3<<12)|((immediate&31)<<7)|0x23

def encode_b(offset, rs1, rs2, f3):
    offset &= 8191
    return ((offset>>12)<<31)|(((offset>>5)&63)<<25)|(rs2<<20)|(rs1<<15)|(f3<<12)|(((offset>>1)&15)<<8)|(((offset>>11)&1)<<7)|0x63

def fixture_roms():
    # First program leaves RAM[512]=57. Second reads it after reset, then
    # exercises the actual top-level branch datapath for twelve outcomes.
    first = [encode_i(57,0,0,1),encode_s(512,0,1),encode_i(0,0,0,0),encode_b(0,0,0,0)]
    second = [encode_i(512,0,2,3,0x03),encode_i(-1,0,0,1),encode_i(1,0,0,2)]
    for kind, pairs in [(0,[(1,1),(1,2)]),(1,[(1,1),(1,2)]),(4,[(1,2),(2,1)]),(5,[(1,2),(2,1)]),(6,[(1,2),(2,1)]),(7,[(1,2),(2,1)])]:
        for rs1,rs2 in pairs:
            second.extend([encode_b(8,rs1,rs2,kind),encode_i(1,0,0,4),encode_i(2,0,0,4)])
    # Negative S/I offsets; exercise byte/halfword sign/zero loads and wb.
    second += [encode_i(516,0,0,5),encode_s(-4,5,1),encode_i(-4,5,0,6,0x03),encode_i(-4,5,4,7,0x03),encode_i(-4,5,1,8,0x03),encode_i(-4,5,5,9,0x03),encode_i(-4,5,2,10,0x03),encode_b(0,0,0,0)]
    return first, second

def compile_fixture(tool, env, directory, roms):
    (directory/'lib').mkdir(parents=True,exist_ok=True)
    for name, words in zip(('moduloMemoriaFibonacci','moduloMemoriaCollatz'),roms):
        entries = ',\n'.join(f'        {index} => x"{word:08X}"' for index,word in enumerate(words))
        source = ('library ieee;\nuse ieee.std_logic_1164.all;\nuse ieee.numeric_std.all;\n'
                  f'entity {name} is port(a: in std_logic_vector(31 downto 0); instruccion: out std_logic_vector(31 downto 0)); end;\n'
                  f'architecture ROM of {name} is\n'
                  'type rom_t is array(0 to 255) of std_logic_vector(31 downto 0);\n'
                  f'constant rom:rom_t := (\n{entries},\n        others=>x"00000013");\n'
                  'begin\nprocess(a)\nvariable valid:boolean;\nbegin\nvalid:=true;\n'
                  "for i in a'range loop if a(i)/='0' and a(i)/='1' then valid:=false; end if; end loop;\n"
                  "instruccion<=(others=>'X');\nif valid then\n"
                  'assert unsigned(a)<=1020 and a(1 downto 0)="00" report "fixture ROM address" severity failure;\n'
                  'if unsigned(a)<=1020 then instruccion<=rom(to_integer(unsigned(a(9 downto 2)))); end if;\nend if;\nend process;\nend;\n')
        (directory/(name+'.vhd')).write_text(source)
    common = ['--std=93','--workdir='+str(directory/'lib')]
    for name in SOURCES:
        source = directory/name if name.startswith('moduloMemoria') else ROOT/'src'/name
        run_tool(tool,env,['-a']+common+[str(source)])
    run_tool(tool,env,['-a']+common+[str(ROOT/'compile/top.vhd'),str(SIM/'tb_top.vhd')])
    run_tool(tool,env,['-e']+common+['tb_top'])
    return common

def check_fixture(tool, env):
    directory = WORK/'fixture'
    roms = fixture_roms()
    common = compile_fixture(tool,env,directory,roms)
    trace = directory/'ramas_reset.vcd'
    run_tool(tool,env,['-r']+common+['tb_top','-gcambiar=true','--assert-level=error','--stop-time=40us','--vcd='+str(trace)])
    return check_trace(trace,0,True,roms)

def check_readback(tool, env):
    # GHDL VCD omits RAM arrays. In an isolated library, preserve every
    # algorithm instruction and redirect its final self-loop to actual LW
    # instructions. The real RAM and complete production datapath are reused.
    roms = tuple(words[:-1]+[0x13]+[
        encode_i(4*index,0,2,20,0x03) for index in range(len(mathematical(program)))
    ]+[encode_b(0,0,0,0)] for program,words in enumerate((FIB,COL)))
    directory = WORK/'readback'
    common = compile_fixture(tool,env,directory,roms)
    reports = []
    for program in (0,1):
        trace = directory/('lectura_'+str(program)+'.vcd')
        run_tool(tool,env,['-r']+common+['tb_top','-gprograma='+str(program),
                 '--assert-level=error','--stop-time=40us','--vcd='+str(trace)])
        model, previous, observed, stable = Architecture(), None, [], 0
        expected = mathematical(program)
        endpoint = (len(roms[program])-1)*4
        for _,frame in vcd_frames(trace):
            if previous and previous.get('tb_top.clk')=='0' and frame.get('tb_top.clk')=='1' and frame.get('tb_top.reset')=='0':
                instruction = trace_value(previous,'instruccion')
                if instruction & 127 == 0x03:
                    index = len(observed)
                    require(index<len(expected),'Readback executed extra load')
                    require(instruction>>20==4*index,'Readback word address/order')
                    actual = trace_value(previous,'dato_memoria')
                    require(actual==expected[index],f'RAM program={program} word={index}: {actual}, expected {expected[index]}')
                    require(trace_value(previous,'dato_escritura')==actual,'Readback memory writeback')
                    observed.append(actual)
                old_pc = model.pc
                model.retire(previous,roms[program])
                require(trace_value(frame,'pc_actual')==model.pc,'Readback registered PC')
                stable = stable+1 if old_pc==model.pc==endpoint else 0
            previous=frame
        require(observed==expected and model.loads==len(expected),'Every physical RAM word must be reloaded')
        require(stable>=5,'Readback terminal self-loop')
        reports.append({'program':program,'words_reloaded':len(observed),'values':observed})
    return reports

class BdeNode:
    def __init__(self, header=''):
        self.header, self.lines, self.children = header, [], []
    def kind(self):
        return self.header.split()[0] if self.header else ''
    def text(self):
        return '\n'.join(self.lines)
    def var(self, name, default=None):
        for node in self.children:
            if node.kind()=='VARIABLES':
                match=re.search(re.escape(name)+r'="([^"]*)"',node.text())
                if match: return match[1]
        return default
    def field(self, key):
        for line in self.lines:
            if line.startswith(key+' '): return line[len(key):].strip()
        raise AssertionError('BDE missing '+key+' in '+self.header)
    def number(self):
        match=re.search(r'(\d+)\s*,',self.header)
        require(match is not None,'BDE object ID missing: '+self.header)
        return int(match[1])

def parse_bde(path):
    root, stack = BdeNode(), []
    current=root
    pending=None
    for raw in path.read_text().splitlines():
        line=raw.strip()
        if not line: continue
        if line=='{':
            require(pending is not None,'BDE anonymous block')
            require(current.lines and current.lines[-1]==pending,'BDE header state')
            current.lines.pop()
            child=BdeNode(pending)
            current.children.append(child)
            stack.append(current)
            current,pending=child,None
        elif line=='}':
            require(stack,'BDE unmatched close')
            current=stack.pop()
            pending=None
        else:
            current.lines.append(line)
            pending=line
    require(not stack,'BDE unclosed block')
    return root

def coord(node):
    return tuple(map(int,re.findall(r'-?\d+',node.field('COORD'))))

def signal_bits(name):
    name=name.lower().replace(' ','')
    match=re.fullmatch(r'(\w+)(?:\((\d+)(?::(\d+))?\))?',name)
    require(match is not None,'BDE invalid signal '+name)
    base,high,low=match.groups()
    if high is None: return (base,)
    high,low=int(high),int(low) if low is not None else int(high)
    return tuple(f'{base}({bit})' for bit in range(high,low-1,-1))

def connection_contract():
    # Independent graph contract from the approved U1-U19 table, not RTL text.
    return {
        'U1':('ContadorPrograma',dict(clk='clk',reset='reset',pc_siguiente='pc_siguiente(31:0)',pc_actual='pc_actual(31:0)')),
        'U2':('moduloMemoriaFibonacci',dict(a='pc_actual(31:0)',instruccion='instruccion_fibonacci(31:0)')),
        'U3':('moduloMemoriaCollatz',dict(a='pc_actual(31:0)',instruccion='instruccion_collatz(31:0)')),
        'U4':('Mux32',dict(d0='instruccion_fibonacci(31:0)',d1='instruccion_collatz(31:0)',sel='programa_sel',y='instruccion(31:0)')),
        'U5':('BancoDeRegistros',dict(a1='instruccion(19:15)',a2='instruccion(24:20)',ad='instruccion(11:7)',di='dato_escritura(31:0)',do1='op1(31:0)',do2='op2(31:0)',clk='clk',we='we')),
        'U6':('Control',dict(opcode='instruccion(6:0)',funct3='instruccion(14:12)',funct7='instruccion(31:25)',reset='reset',operacion='op_elegida(3:0)',we='we',alu_src='alu_src',alu2reg='alu2reg',wem='wem',mem_rd='mem_rd',imm_rd='imm_rd',branch='branch',br_neg='br_neg')),
        'U7':('Mux5',dict(d0='instruccion(24:20)',d1='instruccion(11:7)',sel='imm_rd',y='inmediato_bajo(4:0)')),
        'U8':('Concatenador',dict(bits_altos='instruccion(31:25)',bits_bajos='inmediato_bajo(4:0)',salida='inmediato_12(11:0)')),
        'U9':('signExtension',dict(entrada='inmediato_12(11:0)',salida='inmediato(31:0)')),
        'U10':('Mux32',dict(d0='inmediato(31:0)',d1='op2(31:0)',sel='alu_src',y='operando_b(31:0)')),
        'U11':('ALU',dict(operando_a='op1(31:0)',operando_b='operando_b(31:0)',operacion='op_elegida(3:0)',resultado='resultado(31:0)')),
        'U12':('MemoriaDatos',dict(clk='clk',we='wem',re='mem_rd',funct3='instruccion(14:12)',a='resultado(31:0)',di='op2(31:0)',dato='dato_memoria(31:0)')),
        'U13':('Mux32',dict(d0='dato_memoria(31:0)',d1='resultado(31:0)',sel='alu2reg',y='dato_escritura(31:0)')),
        'U14':('GeneradorInmediato',dict(instruccion='instruccion(31:0)',desplazamiento='desplazamiento(31:0)')),
        'U15':('MuxSalto',dict(desplazamiento='desplazamiento(31:0)',salto='salto_tomado',incremento='incremento(31:0)')),
        'U16':('SumadorPC',dict(pc_actual='pc_actual(31:0)',incremento='incremento(31:0)',pc_siguiente='pc_siguiente(31:0)')),
        'U17':('inv',dict(a='resultado(0)',y='comparacion_negada')),
        'U18':('m2_1',dict(d0='resultado(0)',d1='comparacion_negada',sel='br_neg',y='condicion_salto')),
        'U19':('and2',dict(a='branch',b='condicion_salto',y='salto_tomado')),
    }

def check_bde(path):
    root=parse_bde(path)
    header=next(node for node in root.children if node.kind()=='HEADER')
    symbols={}
    for symbol in header.children:
        if symbol.kind()!='SYMBOL': continue
        names=re.findall(r'"([^"]*)"',symbol.header)
        page=next(child for child in symbol.children if child.kind()=='PAGE')
        body=next(child for child in page.children if child.kind()=='BODY')
        ids=[child.number() for child in body.children if re.search(r'\d+\s*,',child.header)]
        require(len(ids)==len(set(ids)),'Duplicate symbol-local IDs '+names[-1])
        pins={}
        for pin in body.children:
            if pin.kind()!='PIN': continue
            name=pin.var('#NAME')
            pins[pin.number()]=(name, pin.var('#DIRECTION'), coord(pin))
        require(pins,'Symbol without pins '+names[-1])
        symbols[(names[0].lower(),names[-1].lower())]=(pins,body)
    pages=[node for node in root.children if node.kind()=='PAGE']
    schematic=[]
    for page in pages:
        body=next((child for child in page.children if child.kind()=='BODY'),None)
        if body and any(child.kind()=='INSTANCE' for child in body.children):
            schematic.append(body)
    require(len(schematic)==1,'Exactly one circuit page required')
    body=schematic[0]
    # Bare NET declarations have no block and therefore live as body lines.
    objects=list(body.children)+[BdeNode(line) for line in body.lines if line.startswith('NET ')]
    ids=[node.number() for node in objects if re.search(r'\d+\s*,',node.header)]
    require(len(ids)==len(set(ids)),'Duplicate page-local object IDs')
    vertices={node.number():coord(node) for node in objects if node.kind()=='VTX'}
    nets={node.number():node for node in objects if node.kind()=='NET'}
    require(all(node.var('#NAME') for node in nets.values()),'Unnamed circuit NET')
    bits={key:signal_bits(node.var('#NAME')) for key,node in nets.items()}
    owners,adjacency,taps,segments={},{key:{} for key in nets},{},[]
    for segment in objects:
        if segment.kind() not in ('WIRE','BUS'): continue
        net=int(segment.field('NET'))
        require(net in nets,'Segment references absent NET')
        pair=list(map(int,re.findall(r'\d+',segment.field('VTX'))))
        require(len(pair)==2 and all(v in vertices for v in pair),'Segment endpoints missing')
        require((segment.kind()=='WIRE')==(len(bits[net])==1),'Segment bus/wire width mismatch')
        a,b=pair
        require(a!=b and vertices[a]!=vertices[b],'Zero length segment')
        require(vertices[a][0]==vertices[b][0] or vertices[a][1]==vertices[b][1],'Nonorthogonal segment')
        for v,w in ((a,b),(b,a)):
            require(v not in owners or owners[v]==net,'Shared vertex shorts different NETs')
            owners[v]=net
            adjacency[net].setdefault(v,set()).add(w)
        segments.append((segment,net,a,b))
        tapline=next((line for line in segment.lines if line.startswith('BUSTAPS ')),None)
        if tapline:
            require(segment.kind()=='BUS','Tap parent not bus')
            for tap in map(int,re.findall(r'\d+',tapline)):
                require(tap in vertices and tap not in taps,'Invalid/multiple BUSTAP parent')
                taps[tap]=(net,a,b)
    require(set(vertices)==set(owners),'Floating unused VTX')
    for net,graph in adjacency.items():
        require(graph,'NET has no real segments '+str(net))
        reached,queue=set(),[next(iter(graph))]
        while queue:
            v=queue.pop()
            if v in reached: continue
            reached.add(v)
            queue.extend(graph[v]-reached)
        require(reached==set(graph),'Disconnected components in NET '+str(net))
    tap_children=set()
    for tap,(parent,a,b) in taps.items():
        require(tap in owners,'Tap endpoint has no child segment')
        child=owners[tap]
        require(child!=parent and set(bits[child])<set(bits[parent]),'Tap slice does not belong to parent bus')
        x,y=vertices[tap]; ax,ay=vertices[a]; bx,by=vertices[b]
        require(min(ax,bx)<=x<=max(ax,bx) and min(ay,by)<=y<=max(ay,by),'BUSTAP endpoint off parent physical segment')
        tap_children.add(child)
    primitive={
        'inv':{2:('a','IN',(0,-20)),4:('y','OUT',(-120,-20))},
        'm2_1':{12:('d0','IN',(0,-20)),15:('d1','IN',(0,-60)),36:('sel','IN',(-80,-100)),13:('y','OUT',(-160,-40))},
        'and2':{2:('a','IN',(0,-60)),6:('b','IN',(0,-20)),4:('y','OUT',(-160,-40))},
    }
    contract=connection_contract()
    bindings,drivers,instance_nodes={}, {net:[] for net in nets},{}
    for instance in objects:
        if instance.kind()!='INSTANCE': continue
        reference=instance.var('#REFERENCE')
        library=instance.var('#LIBRARY').lower()
        symbol=instance.var('#SYMBOL').lower()
        origin=coord(instance)
        if library=='#builtin':
            require(symbol in primitive,'Unexpected builtin primitive '+symbol)
            require(instance.field('ORIENTATION')=='4','Builtin orientation contract')
            pins=primitive[symbol]
        elif library=='#terminals':
            # Native Input terminals drive a single named top-level wire.
            pins={2:('terminal','OUT',(0,0))}
        else:
            require((library,symbol) in symbols,'Missing embedded symbol '+symbol)
            pins=symbols[(library,symbol)][0]
            require(not any(line.startswith('ORIENTATION ') for line in instance.lines),'Unexpected embedded symbol transform')
        pairs=[tuple(map(int,pair)) for pair in re.findall(r'\(\s*(\d+)\s*,\s*(\d+)\s*\)',instance.field('VERTEXES'))]
        require(len(pairs)==len(pins) and {pin for pin,_ in pairs}==set(pins),'Incomplete/duplicate pin bindings '+str(reference))
        instance_nodes[reference]=instance
        attached={}
        for pin_id,vertex in pairs:
            require(vertex in owners,'Pin endpoint not connected to segment')
            name,direction,local=pins[pin_id]
            require(vertices[vertex]==(origin[0]+local[0],origin[1]+local[1]),'Pin does not land on symbol geometry '+str(reference)+'.'+name)
            net=owners[vertex]
            width=len(signal_bits(name))
            if library!='#terminals':
                require(width==len(bits[net]),'Pin width mismatch '+str(reference)+'.'+name)
            base=name.split('(')[0].lower()
            attached[base]=bits[net]
            if direction.upper()=='OUT': drivers[net].append((reference,base))
        if library=='#terminals':
            require(len(attached)==1 and next(iter(attached.values())) in [('clk',),('reset',),('programa_sel',)],'Unexpected top terminal')
        else:
            require(reference in contract,'Extra processor instance '+str(reference))
            expected_component,expected=contract[reference]
            require(instance.var('#COMPONENT').lower()==expected_component.lower(),'Wrong U block '+reference)
            expected_bits={name:signal_bits(net) for name,net in expected.items()}
            if expected_component.lower()=='and2':
                require(set(attached)==set(expected_bits) and attached['y']==expected_bits['y']
                        and {attached['a'],attached['b']}=={expected_bits['a'],expected_bits['b']},
                        'Branch AND inputs/output mismatch '+reference)
            else:
                require(attached==expected_bits,'Connection contract mismatch '+reference+': '+str(attached))
            bindings[reference]=attached
    require(set(bindings)==set(contract),'Missing U1-U19 instances')
    for net,sources in drivers.items():
        require(len(sources)+(net in tap_children)==1,'Undriven/multiply driven NET '+nets[net].var('#NAME'))
    render_bde(body,symbols,objects,vertices,nets,segments,instance_nodes,primitive)
    return {'instances':len(bindings),'symbols':len(symbols),'nets':len(nets),'vertices':len(vertices),'segments':len(segments),'bus_taps':len(taps),'graph_contract':'U1-U19 all pin bindings, widths, coordinates and physical connectivity','image':'esquema.svg','native_active_hdl':False}

def render_bde(body,symbols,objects,vertices,nets,segments,instances,primitive):
    # Actual BDE symbol geometry/text/segments, not a replacement block diagram.
    xs=[p[0] for p in vertices.values()]; ys=[p[1] for p in vertices.values()]
    x0,y0,x1,y1=min(xs)-300,min(ys)-250,max(xs)+400,max(ys)+300
    svg=[f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="{x0} {y0} {x1-x0} {y1-y0}"><rect x="{x0}" y="{y0}" width="{x1-x0}" height="{y1-y0}" fill="white"/>']
    def text(x,y,value,size=18):
        svg.append(f'<text x="{x}" y="{y}" font-family="sans-serif" font-size="{size}" fill="#16202a">{html.escape(value)}</text>')
    def line(a,b,color='#466c8e',width=2):
        svg.append(f'<line x1="{a[0]}" y1="{a[1]}" x2="{b[0]}" y2="{b[1]}" stroke="{color}" stroke-width="{width}"/>')
    for segment,net,a,b in segments:
        line(vertices[a],vertices[b],width=3 if segment.kind()=='BUS' else 1.5)
    by_id={node.number():node for node in objects if re.search(r'\d+\s*,',node.header)}
    for instance in instances.values():
        library=instance.var('#LIBRARY').lower(); symbol=instance.var('#SYMBOL').lower(); ox,oy=coord(instance)
        if library=='#builtin':
            # Render native primitive outlines from the orientation4 pin geometry.
            if symbol=='inv':
                svg.append(f'<path d="M {ox-10},{oy-50} L {ox-100},{oy-20} L {ox-10},{oy+10} Z" fill="#f1f7fb" stroke="#16202a" stroke-width="2"/>')
                svg.append(f'<circle cx="{ox-108}" cy="{oy-20}" r="8" fill="white" stroke="#16202a"/>')
            else:
                svg.append(f'<rect x="{ox-145}" y="{oy-80}" width="130" height="80" fill="#f1f7fb" stroke="#16202a" stroke-width="2"/>')
                text(ox-135,oy-35,'MUX' if symbol=='m2_1' else '&',20)
            for name,direction,position in primitive[symbol].values():
                p=(ox+position[0],oy+position[1])
                line(p,(p[0]-15 if direction=='IN' else p[0]+15,p[1]))
        elif library!='#terminals':
            pins,symbol_body=symbols[(library,symbol)]
            for shape in symbol_body.children:
                if shape.kind()=='RECT':
                    values=list(map(int,re.findall(r'-?\d+',shape.field('AREA'))))
                    a,b,c,d=values
                    svg.append(f'<rect x="{ox+a}" y="{oy+b}" width="{c-a}" height="{d-b}" fill="#f1f7fb" stroke="#16202a" stroke-width="2"/>')
                elif shape.kind()=='PIN':
                    px,py=coord(shape)
                    name=shape.var('#NAME')
                    text(ox+px+(24 if shape.var('#DIRECTION')=='IN' else -160),oy+py-6,name,15)
                    for drawing in shape.children:
                        if drawing.kind()=='LINE':
                            points=list(map(int,re.findall(r'-?\d+',drawing.field('POINTS'))))
                            line((ox+px+points[0],oy+py+points[1]),(ox+px+points[2],oy+py+points[3]),'#16202a')
    for node in objects:
        if node.kind()!='TEXT': continue
        content=re.search(r'^TEXT "(.*)"$',node.text(),re.M)
        if not content: continue
        label=content[1]
        parent_line=next((line for line in node.lines if line.startswith('PARENT ')),None)
        if parent_line and label.startswith('$'):
            parent=by_id.get(int(parent_line.split()[1]))
            if parent: label=parent.var(label[1:],label)
            if parent and label=='$#NAME' and parent.kind() in ('BUS','WIRE'):
                label=nets[int(parent.field('NET'))].var('#NAME')
        rectangle=list(map(int,re.findall(r'-?\d+',node.field('RECT'))))
        text(rectangle[0],rectangle[3]-3,label)
    svg.append('</svg>')
    (WORK/'esquema.svg').write_text('\n'.join(svg)+'\n')

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--red', action='store_true', help='compile test-first unit gate only')
    args = parser.parse_args()
    WORK.mkdir(parents=True, exist_ok=True)
    (WORK/'lib').mkdir(exist_ok=True)
    (WORK/'comandos.log').write_text('')
    tool, env = ghdl_tool()
    common = ['--std=93','--workdir='+str(WORK/'lib')]
    for name in SOURCES:
        run_tool(tool, env, ['-a']+common+[str(ROOT/'src'/name)])
    run_tool(tool, env, ['-a']+common+[str(SIM/'tb_unidades.vhd')])
    run_tool(tool, env, ['-e']+common+['tb_unidades'])
    if args.red:
        print('RED gate compiled: required units now exist; run full verification next.')
        return
    output = run_tool(tool, env, ['-r']+common+['tb_unidades','--assert-level=error','--stop-time=20us'])
    require('UNIDADES OK' in output, 'Unit test did not reach completion')
    for mode in range(1,9):
        diagnostic = 'moduloMemoriaFibonacci:' if mode<5 else 'moduloMemoriaCollatz:'
        run_tool(tool, env, ['-r']+common+['tb_unidades','-gmodo='+str(mode),'--assert-level=error','--stop-time=20ns'], diagnostic)
    run_tool(tool, env, ['-a']+common+[str(ROOT/'compile/top.vhd'),str(SIM/'tb_top.vhd')])
    run_tool(tool, env, ['-e']+common+['tb_top'])
    reports = []
    for program, switch in [(0,False),(1,False),(0,True)]:
        filename = 'cambio' if switch else ('fibonacci' if program==0 else 'collatz')
        vcd = WORK/(filename+'.vcd')
        run_tool(tool, env, ['-r']+common+['tb_top','-gprograma='+str(program),'-gcambiar='+str(switch).lower(),'--assert-level=error','--stop-time=40us','--vcd='+str(vcd)])
        reports.append(check_trace(vcd, program, switch))
    fixture_report = check_fixture(tool,env)
    readback_report = check_readback(tool,env)
    topology = check_bde(ROOT/'src/top.bde')
    report = {'native_active_hdl':False,'vhdl_standard':'93','units':{'B_displacements':4096,'I_immediates':4096,'S_immediates':4096,'ROM_words_per_program':256,'ROM_invalid_cases_per_program':4,'branch_outcomes':12,'PC_register_and_async_reset':True,'mux_unknown_selectors':True,'load_writeback_and_signed_unsigned_subwords':True},'programs':reports,'fixture':fixture_report,'schematic':topology}
    report['physical_ram_readback'] = readback_report
    (WORK/'resultados.json').write_text(json.dumps(report, indent=2)+'\n')
    print(json.dumps(report, indent=2))
    print('PORTABLE OK. Native Active-HDL opening/regeneration was not performed.')

if __name__ == '__main__':
    try:
        main()
    except (AssertionError, OSError, ValueError) as error:
        print('FAIL:', error, file=sys.stderr)
        sys.exit(1)
