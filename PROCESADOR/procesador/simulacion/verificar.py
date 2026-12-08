#!/usr/bin/env python3
"""Aceptación portable del procesador VHDL-93. No afirma validación nativa Active-HDL."""
from pathlib import Path
import html
import json
import os
import re
import shutil
import subprocess
import sys
from PruebasSegmentacion import aceptar, exigir as require

ROOT = Path(__file__).resolve().parents[1]
SIM = ROOT / 'simulacion'
WORK = SIM / 'work'
FIB = [int(x,16) for x in '00000513 00100593 01E00293 00000393 00000413 00400493 00A42023 00B50633 00B00533 00C005B3 00940433 00138393 FE53C4E3 00000063'.split()]
COL = [int(x,16) for x in '01B00513 00100293 00000413 00A42023 02550463 00157313 00030A63 00A505B3 00A58533 00150513 00000463 00155513 00440413 FC000CE3 00000063'.split()]
SOURCES = ['ALU', 'BancoDeRegistros', 'Control', 'Mux32', 'SelectorInmediato', 'ConcatenadorInmediato', 'ExtensorSigno', 'ContadorPrograma', 'GeneradorDesplazamientoSalto', 'MemoriaDatos', 'SelectorIncrementoPC', 'SumadorPC', 'MemoriaFibonacci', 'MemoriaCollatz', 'MemoriaPrograma', 'RegistrosSegmentacion', 'UnidadReenvio', 'DeteccionRiesgos', 'ControlFlujo']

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
    """Contrato del plan, independiente del generador y de los mapas VHDL observados."""
    def bus(n, ancho=32): return f'{n}({ancho-1}:0)'
    def directos(nombres): return {x:x for x in nombres.split()}
    c = {
      'ContadorPC': ('ContadorPrograma', dict(clk='clk',reset='reset',habilitar='habilitar_pc',pc_siguiente=bus('pc_siguiente'),pc_actual=bus('pc_if'))),
      'MemoriaInstrucciones': ('MemoriaPrograma',dict(a=bus('pc_if'),programa_sel='programa_sel',instruccion=bus('instruccion_if'),fallo_busqueda=bus('fallo_if',2))),
      'RegistroIFID': ('RegistroIFID',dict(clk='clk',reset='reset',habilitar='habilitar_pc',descartar='descartar',pc_entrada=bus('pc_if'),instruccion_entrada=bus('instruccion_if'),fallo_entrada=bus('fallo_if',2),pc_salida=bus('pc_id'),instruccion_salida=bus('instruccion_id'),fallo_salida=bus('fallo_id',2),valida_salida='valida_id')),
      'BancoRegistros': ('BancoDeRegistros',dict(clk='clk',we='escribir_registro',ad=bus('rd_wb',5),di=bus('dato_escritura_wb'),a1='instruccion_id(19:15)',a2='instruccion_id(24:20)',do1=bus('op1_id'),do2=bus('op2_id'))),
      'Decodificacion': ('Control',dict(opcode='instruccion_id(6:0)',funct7='instruccion_id(31:25)',funct3='instruccion_id(14:12)',reset='reset',operacion=bus('operacion_id',4),**{x:x+'_id' for x in 'we alu_src alu2reg wem mem_rd imm_rd branch br_neg usa_rs1 usa_rs2'.split()})),
      'SelectorInmediato': ('SelectorInmediato',dict(d0='instruccion_id(24:20)',d1='instruccion_id(11:7)',sel='imm_rd_id',y=bus('inmediato_bajo_id',5))),
      'ConcatenadorInmediato': ('ConcatenadorInmediato',dict(bits_altos='instruccion_id(31:25)',bits_bajos=bus('inmediato_bajo_id',5),salida=bus('inmediato_12_id',12))),
      'ExtensorSigno': ('ExtensorSigno',dict(entrada=bus('inmediato_12_id',12),salida=bus('inmediato_id'))),
      'GeneradorDesplazamientoSalto': ('GeneradorDesplazamientoSalto',dict(instruccion=bus('instruccion_id'),desplazamiento=bus('desplazamiento_id'))),
      'Reenvio': ('UnidadReenvio',dict(**{x:bus(x,5) for x in 'rs1_ex rs2_ex rd_mem rd_wb'.split()},**{x:bus(x) for x in 'op1_ex op2_ex resultado_mem dato_escritura_wb op1_reenviado op2_reenviado'.split()},**directos('valida_mem we_mem mem_rd_mem valida_wb we_wb'))),
      'Riesgos': ('DeteccionRiesgos',dict(rs1_id='instruccion_id(19:15)',rs2_id='instruccion_id(24:20)',rd_ex=bus('rd_ex',5),**directos('valida_id usa_rs1_id usa_rs2_id valida_ex we_ex mem_rd_ex pausa'))),
      'SelectorOperandoALU': ('Mux32',dict(d0=bus('inmediato_ex'),d1=bus('op2_reenviado'),sel='alu_src_ex',y=bus('operando_b_ex'))),
      'UnidadALU': ('ALU',dict(operando_a=bus('op1_reenviado'),operando_b=bus('operando_b_ex'),operacion=bus('operacion_ex',4),resultado=bus('resultado_ex'))),
      'Flujo': ('ControlFlujo',dict(**{x:bus(x) for x in 'pc_if pc_ex desplazamiento_ex pc_siguiente'.split()},fallo_ex=bus('fallo_ex',2),comparacion_ex='resultado_ex(0)',**directos('reset pausa valida_ex branch_ex br_neg_ex valida_mem wem_mem mem_rd_mem valida_wb we_wb salto_tomado habilitar_pc descartar burbuja_ex escribir_registro escribir_memoria leer_memoria'))),
      'MemoriaDatos': ('MemoriaDatos',dict(clk='clk',we='escribir_memoria',re='leer_memoria',funct3=bus('funct3_mem',3),a=bus('resultado_mem'),di=bus('dato_almacenar_mem'),dato=bus('dato_memoria_mem'))),
      'SelectorEscrituraWB': ('Mux32',dict(d0=bus('dato_memoria_wb'),d1=bus('resultado_wb'),sel='alu2reg_wb',y=bus('dato_escritura_wb'))),
    }
    campos = {
      'RegistroIDEX': [('valida',1),('fallo',2),('pc',32),('op1',32),('op2',32),('inmediato',32),('desplazamiento',32),('rs1',5),('rs2',5),('rd',5),('funct3',3),('operacion',4)]+[(x,1) for x in 'we alu_src alu2reg wem mem_rd branch br_neg'.split()],
      'RegistroEXMEM': [('valida',1),('resultado',32),('dato_almacenar',32),('rd',5),('funct3',3)]+[(x,1) for x in 'we alu2reg wem mem_rd'.split()],
      'RegistroMEMWB': [('valida',1),('resultado',32),('dato_memoria',32),('rd',5),('we',1),('alu2reg',1)],
    }
    especiales={'rs1':'instruccion_id(19:15)','rs2':'instruccion_id(24:20)','rd':'instruccion_id(11:7)','funct3':'instruccion_id(14:12)'}
    for ref, anterior, etapa in [('RegistroIDEX','id','ex'),('RegistroEXMEM','ex','mem'),('RegistroMEMWB','mem','wb')]:
        ports=dict(clk='clk',reset='reset')
        if ref=='RegistroIDEX': ports['burbuja']='burbuja_ex'
        for x,ancho in campos[ref]:
            entrada=especiales[x] if ref=='RegistroIDEX' and x in especiales else 'op2_reenviado' if x=='dato_almacenar' else x+'_'+anterior
            if ':' not in entrada and '(' not in entrada and ancho>1: entrada=bus(entrada,ancho)
            ports[x+'_entrada']=entrada
            ports[x+'_salida']=bus(x+'_'+etapa,ancho) if ancho>1 else x+'_'+etapa
        c[ref]=(ref,ports)
    return c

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
            # Native Input terminals drive a single named ProcesadorSegmentado-level wire.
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
            require(len(attached)==1 and next(iter(attached.values())) in [('clk',),('reset',),('programa_sel',)],'Unexpected ProcesadorSegmentado terminal')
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
    require(set(bindings)==set(contract),'Faltan instancias segmentadas')
    for net,sources in drivers.items():
        require(len(sources)+(net in tap_children)==1,'Undriven/multiply driven NET '+nets[net].var('#NAME'))
    from GenerarEsquema import netlist
    rtl = netlist()
    require({ref for ref, _, _ in rtl} == set(bindings), 'Instancias BDE/netlist distintas')
    for ref, entity, maps in rtl:
        require(entity.lower() == contract[ref][0].lower(), 'Entidad BDE/netlist distinta')
        require(set(maps) == set(bindings[ref]), 'Puertos BDE/netlist distintos')
        for port, actual in maps.items():
            actual = re.sub(r'\s+downto\s+', ':', actual, flags=re.I).replace(' ', '')
            width = len(bindings[ref][port])
            if '(' not in actual and width > 1:
                actual += f'({width-1}:0)'
            require(signal_bits(actual) == bindings[ref][port], f'BDE/netlist: {ref}.{port}')
    render_bde(body,symbols,objects,vertices,nets,segments,instance_nodes,primitive)
    return {'instances':len(bindings),'symbols':len(symbols),'nets':len(nets),'vertices':len(vertices),'segments':len(segments),'bus_taps':len(taps),'graph_contract':'Pipeline: pines, anchos, geometria, taps y conectividad fisica','image':'esquema.svg','native_active_hdl':False}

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
                    text(ox+px+(24 if shape.var('#DIRECTION')=='IN' else -len(name)*8-24),oy+py-6,name,15)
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
    WORK.mkdir(parents=True, exist_ok=True)
    library = WORK / 'biblioteca_segmentada'
    library.mkdir(exist_ok=True)
    (WORK/'comandos.log').write_text('')
    tool, env = ghdl_tool()
    common = ['--std=93', '--workdir='+str(library)]
    orden=[line.strip().replace('\\','/').removeprefix('./') for line in (ROOT/'compilation.order').read_text().splitlines() if line.strip()]
    require(orden == ['fuentes/'+x+'.vhd' for x in SOURCES]+['fuentes/ProcesadorSegmentado.bde'], 'Orden de compilacion distinto al contrato')
    for ruta in orden:
        require((ROOT/ruta).is_file(), 'Fuente registrada inexistente: '+ruta)
    for line in (ROOT/'processor.adf').read_text().splitlines():
        if line.startswith('.\\') and '=' in line:
            ruta=line.split('=',1)[0].replace('\\','/')
            require((ROOT/ruta).is_file(), 'ADF apunta a archivo inexistente: '+ruta)
    for name in SOURCES:
        run_tool(tool,env,['-a']+common+[str(ROOT/'fuentes'/(name+'.vhd'))])
    run_tool(tool,env,['-a']+common+[str(ROOT/'compile/ProcesadorSegmentado.vhd')])
    bancos=['BancoPruebasUnidades','BancoPruebasProcesador','BancoPruebasMemoriaPrograma']
    for name in bancos:
        run_tool(tool,env,['-a']+common+[str(SIM/(name+'.vhd'))])
        run_tool(tool,env,['-e']+common+[name])
    salida=run_tool(tool,env,['-r']+common+['BancoPruebasUnidades','--assert-level=error','--stop-time=20us'])
    require('UNIDADES OK' in salida,'Unidades no finalizaron')
    for mode in range(1,9):
        diagnostico='MemoriaFibonacci:' if mode<5 else 'MemoriaCollatz:'
        run_tool(tool,env,['-r']+common+['BancoPruebasUnidades','-gmodo='+str(mode),'--assert-level=error','--stop-time=20ns'],diagnostico)
    casos=aceptar(ROOT,tool,env,common,run_tool,vcd_frames,FIB,COL,mathematical)
    esquema=check_bde(ROOT/'fuentes/ProcesadorSegmentado.bde')
    informe={'native_active_hdl':False,'vhdl_standard':'93','unidades':'OK','casos':casos,'esquema':esquema}
    (WORK/'resultados.json').write_text(json.dumps(informe,indent=2)+'\n')
    print('UNIDADES OK; '+str(len(casos))+' escenarios de integracion OK')
    print('Fibonacci: 30 stores y 30 readbacks; Collatz: 112 stores y 112 readbacks')
    print('Demo42 / Demo84: misma biblioteca, RAM[0x100]=42/84; LW y WB comprobados')
    print('BDE/netlist OK: '+str(esquema['instances'])+' instancias, '+str(esquema['nets'])+' redes')
    print('PORTABLE OK. Pendiente apertura/DRC/regeneracion/simulacion nativas Active-HDL.')


if __name__=='__main__':
    try:
        main()
    except (AssertionError,OSError,ValueError) as error:
        print('FAIL:',error,file=sys.stderr)
        sys.exit(1)
