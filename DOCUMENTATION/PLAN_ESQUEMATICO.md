# Plan aprobado: esquema del procesador de un ciclo

## Alcance
Autorizado por el usuario en esta conversación. Escribir solamente dentro de `Mi equipo/`. `DOCUMENTATION/` y `Otro equipo` son de solo lectura. Referencia visual principal: página 28 de 29 de `DOCUMENTATION/05 PROCESADOR DE UN CICLO (SALTOS).pdf`. Referencia de formato y topología: `DOCUMENTATION/Otro equipo/InstruccionesTipoR_I_L_S_y_B/src/main.bde`. No copiar sus ROM desconectadas ni su discrepancia entre BDE y netlist.

## Diseño e interfaces compartidas
VHDL-93, std_logic_1164/numeric_std. PC y direcciones de 32 bits. Entidad/arquitectura top(top), entradas clk, reset, programa_sel. Selección: 0=Fibonacci, 1=Collatz; cambiar durante reset. Sin entrada externa de instrucciones. El BDE es la fuente real de interconexión.

| Instancia | Bloque | Puertos y conexiones |
|---|---|---|
| U1 | ContadorPrograma | clk,reset,pc_siguiente:in(31:0); pc_actual:out(31:0). Es SOLO registro PC, reset asíncrono alto |
| U2 | moduloMemoriaFibonacci | a:in(31:0)=pc_actual; instruccion:out(31:0)=instruccion_fibonacci |
| U3 | moduloMemoriaCollatz | a:in(31:0)=pc_actual; instruccion:out(31:0)=instruccion_collatz |
| U4 | Mux32 | d0=instruccion_fibonacci,d1=instruccion_collatz,sel=programa_sel,y=instruccion |
| U5 | BancoDeRegistros | a1=instr(19:15),a2=instr(24:20),ad=instr(11:7),di=dato_escritura,do1=op1,do2=op2,clk=clk,we=we |
| U6 | Control | opcode=instr(6:0),funct3=instr(14:12),funct7=instr(31:25),reset=reset; operacion=op_elegida; we,alu_src,alu2reg,wem,mem_rd,imm_rd,branch,br_neg |
| U7 | Mux5 | d0:in(4:0)=instr(24:20),d1:in(4:0)=instr(11:7),sel:in=imm_rd,y:out(4:0)=inmediato_bajo |
| U8 | Concatenador | bits_altos=instr(31:25),bits_bajos=inmediato_bajo,salida=inmediato_12(11:0) |
| U9 | signExtension | entrada=inmediato_12,salida=inmediato(31:0) |
| U10 | Mux32 | d0=inmediato,d1=op2,sel=alu_src,y=operando_b |
| U11 | ALU | operando_a=op1,operando_b=operando_b,operacion=op_elegida,resultado=resultado |
| U12 | MemoriaDatos | clk=clk,we=wem,re=mem_rd,funct3=instr(14:12),a=resultado,di=op2,dato=dato_memoria; BYTES=4096 por defecto |
| U13 | Mux32 | d0=dato_memoria,d1=resultado,sel=alu2reg,y=dato_escritura |
| U14 | GeneradorInmediato | instruccion:in(31:0)=instruccion; desplazamiento:out(31:0)=desplazamiento. Solo reordena/extiende B: instr31 & instr7 & instr30:25 & instr11:8 & 0 |
| U15 | MuxSalto | desplazamiento:in(31:0),salto:in=salto_tomado,incremento:out(31:0). 0->4,1->desplazamiento,otro->X |
| U16 | SumadorPC | pc_actual,incremento:in(31:0); pc_siguiente:out(31:0), suma modular de 32 bits |
| U17 | inversor | resultado(0)->comparacion_negada |
| U18 | mux de 1 bit | 0=resultado(0),1=comparacion_negada,selector=br_neg,salida=condicion_salto |
| U19 | AND | branch AND condicion_salto -> salto_tomado |

Las señales de la tabla son nombres estables de observación. La dirección de escritura se observa en el puerto real `uut.U5.ad`, conectado a instruccion(11:7); las primitivas de comparación usan directamente resultado(0). Los campos se extraen con conectividad BDE real, no rótulos decorativos. Reutilizar primitivas inv/m2_1/and2 como en la referencia. No ocultar la lógica U17-U19 en una entidad completa.

## ROM
Crear src/moduloMemoriaFibonacci.vhd y src/moduloMemoriaCollatz.vhd, entidades homónimas, interfaz a/instruccion de 32 bits. 256 palabras constantes por ROM, mismas instrucciones que MemFibonacci30 y MemCollatz de la referencia; resto NOP 00000013. Sin archivos externos, sin textio. Dirección desconocida produce X sin conversión; dirección binaria debe ser alineada a 4 y <=1020 antes de indexar. Fallo explícito fuera de contrato, sin alias por truncación.

Fibonacci: 30 términos F(0)..F(29), 30 stores en direcciones 0..116, último 514229, PC final52, x7=30,x8=120,x10=832040,x11=1346269. Collatz: semilla27, 112 valores incluidos27 y1, stores en0..444, PC final56,x10=1,x8=444. Ambos terminan con BEQ x0,x0,0, no HALT inventado.

## Archivos
Reutilizar sin cambios funcionales alu.vhd, bancoderegistros.vhd, control.vhd, memoriadatos.vhd, mux32.vhd, concatenador.vhd. Corregir comentarios de signExtension.vhd. Modificar contadorprograma.vhd y generadorinmediato.vhd según interfaces anteriores. Crear mux5.vhd,muxsalto.vhd,sumadorpc.vhd y ambas ROM. Construir src/top.bde y su instantánea estructural compile/top.vhd, marcada honestamente portable hasta regeneración nativa. Actualizar processor.adf,compile.cfg,compilation.order. Las fuentes antiguas logicasalto.vhd y memoriaprograma.vhd quedan fuera del circuito/compilación activa, sin borrar respaldos.

## Verificación
Crear sim/tb_unidades.vhd,sim/tb_top.vhd,sim/verificar.py. Fixtures, biblioteca, VCD y resultados generados solo en sim/work/. Pruebas de comportamiento: PC/inmediatos/mux/ROM; ramas tomadas/no tomadas; cargas/stores/writeback; ejecución independiente de ambos programas comparando cada retiro y cada store con un modelo de referencia y cada palabra con la secuencia matemática. Comprobar bucle final y ausencia de escrituras en reset. Analizador estático BDE: IDs por ámbito, símbolos/pines/VTX/NET/segmentos, anchos, conectividad completa y correspondencia con la netlist portable. Validación estática no reemplaza apertura/regeneración nativa.

## Secuencia de trabajo y registro
1. Escribir verificación y observar el fallo por los bloques ausentes antes de implementar RTL.
2. Implementar interfaces de PC/inmediatos y cinco módulos nuevos.
3. Construir BDE (esquema) y netlist estructural fiel; registrar el proyecto.
4. Ejecutar verificación portable completa, inspección estática/visual del BDE y revisión independiente.
5. Si Active-HDL está disponible, abrir y regenerar BDE y repetir simulación; si no, declarar ese límite explícitamente.

No hay repositorio Git establecido en la inspección previa: no inventar commits ni exigir worktrees que modifiquen fuera de Mi equipo. La implementación y sus registros permanecen en la carpeta autorizada. No instalar dependencias del sistema.

## Progreso
- PC separado: prueba roja observada por ausencia de pc_siguiente/pc_actual; prueba del registro puro pasa a 6 ns.
- Bloques nuevos: gate rojo por ausencia de mux5.vhd; gate de análisis VHDL-93 y simulación por puertos pasan tras implementación.
- BDE construido: 19 instancias, 38 redes, 7 extracciones BUSTAPS; anchos, pines, vértices, segmentos y contrato de conexiones comprobados por el verificador.
- Simulación portable completa: Fibonacci guarda 30 palabras y alcanza PC=52; Collatz guarda 112 palabras y alcanza PC=56. Se comparan todos los retiros y stores con un intérprete y la secuencia matemática, no solo el valor final.
- Cambio de programa bajo reset, persistencia de RAM y doce resultados de ramas probados mediante biblioteca de fixtures aislada.
- Vista generada de la geometría del BDE inspeccionada en sim/work/esquema.svg; no es una captura de Active-HDL.
- Readback físico: en bibliotecas aisladas, los programas conservan todas sus instrucciones de cálculo y sustituyen únicamente el bucle final por cargas LW de auditoría. Se recargaron y compararon las 30 palabras de Fibonacci y las 112 de Collatz desde la RAM real. Las ROM de producción no se alteran para esta prueba.
- Revisión independiente: un hallazgo importante sobre la dependencia de un alias exclusivo de la instantánea portable. Corregido y demostrado RED (Missing/ambiguous stable observation ad) -> GREEN mediante la suite completa.
- Ruling: observar el puerto real U5.ad, no crear un alias ad solo en la instantánea — conserva la correspondencia con el esquema y permite repetir la verificación después de regenerar — coste si cambia la jerarquía del simulador: adaptar la ruta del puerto en el lector VCD.
- Aceptación final: python3 sim/verificar.py termina con código0 y PORTABLE OK. Informe en sim/work/resultados.json, salida completa en sim/work/aceptacion.log. No hay hallazgos de revisión conocidos pendientes; la validación nativa queda expresamente no ejercida.

## Uso y reproducción

Desde `Mi equipo/processor/`:

```sh
python3 sim/verificar.py
```

El runner usa GHDL de PATH, la variable GHDL o la distribución local ya disponible, copiada a `.verification/usr/` sin instalar paquetes del sistema. Solo genera artefactos bajo sim/work/. El informe completo queda en sim/work/resultados.json y los comandos/diagnósticos en sim/work/comandos.log.

En Active-HDL: abrir el workspace existente de Mi equipo, activar processor y compilar los componentes en compilation.order antes de regenerar src/top.bde. Seleccionar top(top), no el banco ni el PC. Estimular clk con periodo20ns; reset=1 y programa_sel=0 para Fibonacci o1 para Collatz; liberar reset tras40ns y simular40us. Observar pc_actual,instruccion,op1,op2,resultado,dato_memoria,dato_escritura,we,wem y salto_tomado, además de la RAM U12 y banco U5.

Para cambiar de programa: poner reset=1, fijar programa_sel, dejar asentar las señales y liberar reset. El reset no limpia RAM ni los registros generales; los programas inicializan su estado de trabajo y sobrescriben sus propias salidas. No interpretar datos restantes de una ejecución anterior como resultados de la nueva.

La instantánea compile/top.vhd está marcada como portable. Active-HDL debe regenerarla desde el esquema; no hay evidencia de apertura, regeneración ni compilación nativas en este entorno.
