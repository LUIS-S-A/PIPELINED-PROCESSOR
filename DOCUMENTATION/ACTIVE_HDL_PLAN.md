# Procesador de un ciclo documentado para Active-HDL

## Contexto
Completar las diez instrucciones R, nueve I, cinco cargas L, tres almacenamientos S y seis instrucciones de control de los documentos de `DOCUMENTATION/`, partiendo del proyecto existente. Todos los cambios deben permanecer dentro de `PROCESSOR/processor/`; `src/top.bde` seguirá siendo el módulo superior real, no un esquema decorativo que oculte otro procesador completo. El usuario eligió una memoria de programa interna cargada desde un archivo hexadecimal, con Fibonacci como ejemplo.

Usar VHDL-93, `ieee.std_logic_1164` y `ieee.numeric_std`, sin bibliotecas propietarias ni paquetes aritméticos Synopsys. Esta es la máquina educativa documentada, no una implementación de toda RV32I: no añadir JAL/JALR, instrucciones U, multiplicación, CSR ni excepciones arquitectónicas no descritas.

## Evidencia y decisiones fijadas
Todas las rutas de implementación que siguen son relativas a `PROCESSOR/processor/`; las referencias `DOCUMENTATION/` son relativas a la raíz del repositorio y son de solo lectura.

- `DOCUMENTATION/01 INSTRUCCIONES_TIPO_R.pdf`, pp.2–15: tabla R y campos; `02 INSTRUCCIONES_TIPO_I.pdf`, pp.5–15: inmediatos con signo de 12 bits, shamt de 5 bits y tabla de las nueve instrucciones I. No existe SUBI.
- `DOCUMENTATION/02 INSTRUCCIONES_TIPO_L_S.pdf`, pp.6–22: direcciones por byte, inmediatos I/S, extensión con signo o ceros y las ocho operaciones L/S. La p.16 carga una media palabra desde dirección 33: no truncar los bits bajos ni rechazar accesos de datos no alineados. Las pp.19–20 contienen etiquetas imprecisas sobre signo/alineación; SH/SB guardan solamente los 16/8 bits bajos, sin extender ni modificar otros bytes.
- `DOCUMENTATION/05 PROCESADOR DE UN CICLO (SALTOS).pdf`, pp.3–4,12–13,24–28: seis operaciones B, inmediato reordenado de 13 bits con bit 0 implícito cero, comparación SEQ/SLT/SLTU, inversión y habilitación AND del salto. El destino es PC actual + desplazamiento, no PC+4+desplazamiento. La cota positiva impresa 4095 en p.12 solo puede ser 4094 por el bit cero implícito.
- Los códigos internos de ALU de las tablas finales no coinciden con los actuales de `src/ALU.vhd`/`src/control.vhd`. Migrar ambos juntos; no conservar dos convenciones.
- `DOCUMENTATION/00 BANCO DE REGISTROS.pdf`, pp.13–18, y `00 BANCO DE REGISTROS+ALU.pdf`, pp.15–24: dos lecturas asíncronas, escritura sincronizada y realimentación de ALU. `DOCUMENTATION/BancoDeRegistros.vhd` y `src/BancoDeRegistros.vhd` contienen la misma excepción educativa: x0 siempre lee cero, x28=`DEADBEEF` y x29=`CAFEBABE` se fuerzan en cada flanco. Conservar ese comportamiento y la interfaz del banco, sin reset añadido ni inicialización inventada de los demás registros.
- `compile/top.vhd:25–134` es una instantánea antigua: entradas `clk`/`Instruccion`, tres componentes, sin PC ni memorias; declara `Control.valida` aunque la entidad actual ofrece `we`. El esquema también conserva `valida`. Corregir el esquema y su representación VHDL, no solo uno de ellos.
- `processor.adf:35–49` registra tres fuentes RTL y `top.bde`, con `compile/top.vhd` marcado como salida del esquema; `compilation.order` empieza por el esquema. `compile.cfg:1–4` selecciona actualmente `bancoderegistros`, no `top`.
- No hay LSP configurado. Antes de cambiar la entidad Control, localizar consumidores con `grep` de `Control`, `valida`, `operacion` en `src/` y `compile/top.vhd`; los consumidores activos observados son las declaraciones/instancias de `src/top.bde` y `compile/top.vhd`. `src/top.bak` es un respaldo no registrado: no migrarlo ni borrarlo.
- No se encontró infraestructura de pruebas en las fuentes/proyecto leídos. Los nuevos módulos de inmediatos, mux, PC, decisión de salto y memorias no tienen equivalentes existentes: crearlos para completar los bloques ausentes, reutilizando ALU, Control y BancoDeRegistros.

## Enfoque

### 1. Fijar una sola convención de ejecución y completar R/I

- [ ] Modificar `src/ALU.vhd` manteniendo exactamente su entidad existente: entradas `operando_a`, `operando_b : std_logic_vector(31 downto 0)`, `operacion : std_logic_vector(3 downto 0)`; salida `resultado : std_logic_vector(31 downto 0)`. Conservar sus operaciones aritméticas/lógicas y cambiar los selectores a esta tabla. Añadir SEQ, resultado `00000001` si A=B y `00000000` si no; es una operación interna para ramas, no una nueva instrucción R.

| Operación | Selector ALU | funct3 R/I | funct7 R / instrucción especial |
|---|---|---|---|
| ADD / ADDI | `0000` | `000` | R `0000000`; I inmediato libre |
| SUB | `0001` | `000` | R `0100000` |
| SLL / SLLI | `0010` | `001` | `0000000` |
| SLT / SLTI | `0100` | `010` | R `0000000`; I inmediato libre |
| SLTU / SLTIU | `0110` | `011` | R `0000000`; I inmediato libre |
| SEQ interno | `0111` | — | solo comparación BEQ/BNE |
| XOR / XORI | `1000` | `100` | R `0000000`; I inmediato libre |
| SRL / SRLI | `1010` | `101` | `0000000` |
| SRA / SRAI | `1011` | `101` | `0100000` |
| OR / ORI | `1100` | `110` | R `0000000`; I inmediato libre |
| AND / ANDI | `1110` | `111` | R `0000000`; I inmediato libre |

Suma/resta módulo 2^32 sin trap de overflow; SLT firmado y SLTU sin signo; desplazamiento por B(4 downto 0), SRA conserva signo. Selector no reconocido produce cero como hoy. No convertir shamt a entero para operaciones que no lo usan; en desplazamientos con shamt desconocido producir X sin convertir metavalores a cero.

- [ ] Ampliar `Control` en `src/control.vhd`: entradas actuales `opcode(6 downto 0)`, `funct7(6 downto 0)`, `funct3(2 downto 0)` y nueva `reset : in std_logic`; salida actual `operacion(3 downto 0)` y `we : out std_logic`, más `alu_src`, `alu2reg`, `wem`, `mem_rd`, `imm_rd`, `branch`, `br_neg : out std_logic`. Todas son combinacionales. Dar valores predeterminados `operacion="1111"`, resto `'0'`; solo aceptar instrucciones cuando `reset='0'` y la combinación completa sea válida. No interpretar X de reset/opcode como habilitación.
- R opcode=`0110011`: aceptar únicamente las diez parejas funct7/funct3 de la tabla; `we=1`, `alu_src=1`, `alu2reg=1`.
- I opcode=`0010011`: aceptar las nueve operaciones I de la tabla; `we=1`, `alu_src=0`, `alu2reg=1`. En ADDI/SLTI/SLTIU/XORI/ORI/ANDI no validar funct7 porque esos bits son parte del inmediato. En SLLI/SRLI/SRAI validar sus siete bits altos exactamente. Los inmediatos lógicos y SLTIU también se extienden con signo; SLTIU compara después los patrones de 32 bits como unsigned.
- La polaridad de mux será la del diagrama final de L/S/control: `alu_src=0` selecciona inmediato, `1` selecciona rs2; `alu2reg=0` selecciona memoria, `1` selecciona ALU. No copiar la polaridad inversa del esquema preliminar de tipo I p.15.
- [ ] Crear `src/GeneradorInmediato.vhd`, entidad `GeneradorInmediato`: entradas `instruccion : std_logic_vector(31 downto 0)` e `imm_rd : std_logic`; salidas `inmediato`, `desplazamiento : std_logic_vector(31 downto 0)`. `inmediato=sign_extend(instruccion(31 downto 25) & bajo)`; bajo=`instruccion(11 downto 7)` con imm_rd=1, o `instruccion(24 downto 20)` con imm_rd=0. `desplazamiento=sign_extend(instruccion(31) & instruccion(7) & instruccion(30 downto 25) & instruccion(11 downto 8) & '0')`. No desplazar otra vez el inmediato B. imm_rd desconocido produce X en inmediato, no un índice o selección arbitraria.
- [ ] Crear `src/Mux32.vhd`, entidad `Mux32`: `d0,d1 : in std_logic_vector(31 downto 0)`, `sel : in std_logic`, `y : out std_logic_vector(31 downto 0)`; sel=0→d0, sel=1→d1, otro→X. Se reutilizará en la entrada B de ALU y en writeback.
- [ ] Dejar `BancoDeRegistros` funcionalmente intacto. No reemplazarlo con el dibujo de ejemplos que intercambia a1/a2: rs1 alimenta a1/do1/ALU A y rs2 alimenta a2/do2.

**Resultado comprobable:** las operaciones R existentes conservan sus resultados con los selectores nuevos y las nueve I usan el inmediato correcto; codificaciones reservadas y reset no escriben estado.

### 2. Implementar las ocho operaciones de memoria por byte

Depende del controlador y del inmediato del paso 1; su implementación puede hacerse independientemente del PC del paso 3.

- [ ] Ampliar la decodificación de Control según la tabla. funct7 no se valida en L/S. Todas usan ALU ADD, `alu_src=0`; L: `we=1`, `mem_rd=1`, `alu2reg=0`, `imm_rd=0`; S: `we=0`, `wem=1`, `imm_rd=1`. Las salidas no mencionadas conservan cero.

| Instrucción | opcode | funct3 | Transferencia |
|---|---|---|---|
| LB | `0000011` | `000` | 8 bits, extender signo |
| LH | `0000011` | `001` | 16 bits, extender signo |
| LW | `0000011` | `010` | 32 bits |
| LBU | `0000011` | `100` | 8 bits, extender ceros |
| LHU | `0000011` | `101` | 16 bits, extender ceros |
| SB | `0100011` | `000` | guardar di(7 downto 0) |
| SH | `0100011` | `001` | guardar di(15 downto 0) |
| SW | `0100011` | `010` | guardar di(31 downto 0) |

- [ ] Crear `src/MemoriaDatos.vhd`, entidad `MemoriaDatos`, generic `BYTES : positive := 4096`; entradas `clk`, `we`, `re : std_logic`, `funct3 : std_logic_vector(2 downto 0)`, `a`, `di : std_logic_vector(31 downto 0)`; salida `dato : std_logic_vector(31 downto 0)`. Array de BYTES elementos de 8 bits, inicializado a cero en simulación. Lectura combinacional con re=1, escritura únicamente con rising_edge(clk) y we=1. No añadir un ciclo de latencia a las cargas.
- Little-endian: memoria[a+i] contiene di(8*i+7 downto 8*i) al guardar. Leer 1/2/4 bytes consecutivos desde la dirección completa; soportar accesos no alineados y que crucen una palabra. SB/SH preservan bytes vecinos. Offset firmado y dirección efectiva se calculan en la ALU, no dentro de la memoria.
- re=0 produce cero y no intenta convertir `a`. Si una dirección activa contiene X, lectura produce X y escritura no modifica el array; emitir assertion de fallo para escritura activa indeterminada en el flanco. Para dirección binaria activa, comprobar primero el intervalo unsigned completo `a <= BYTES-ancho` y después convertir a entero: nunca truncar dirección, envolver al principio del array, convertir 0xFFFFFFFF a integer ni escribir parcialmente antes de detectar salida de rango. Acceso binario fuera de rango → assertion severity failure; sin trap hardware nuevo. funct3 inválido no habilita acceso desde Control; a nivel de unidad con re/we activos también debe fallar explícitamente.
- El reset del top inhibe accesos mediante Control; no vacía RAM ni el banco al reiniciar PC.

**Resultado comprobable:** guardar y recargar palabras/medias palabras/bytes conserva orden y vecinos; LB/LH distinguen extensión de signo frente a LBU/LHU, incluso desde dirección 33.

### 3. Ejecutar programas y resolver las seis ramas mediante la ALU

- [ ] Añadir a Control opcode B=`1100011`. Las seis combinaciones siguientes desactivan we/wem/mem_rd, usan `alu_src=1`, `imm_rd=1`, `branch=1`; ignorar funct7 por ser inmediato. Cualquier otro funct3 B es inválido y mantiene branch=0.

| Instrucción | funct3 | Operación ALU | br_neg |
|---|---|---|---|
| BEQ | `000` | SEQ `0111` | 0 |
| BNE | `001` | SEQ `0111` | 1 |
| BLT | `100` | SLT `0100` | 0 |
| BGE | `101` | SLT `0100` | 1 |
| BLTU | `110` | SLTU `0110` | 0 |
| BGEU | `111` | SLTU `0110` | 1 |

- [ ] Crear `src/LogicaSalto.vhd`, entidad `LogicaSalto`: entradas `branch`, `br_neg`, `comparacion : std_logic`; salida `salto : std_logic`. Implementar exactamente `salto <= branch and (comparacion xor br_neg)`, conectando comparacion al bit 0 de ALU. No añadir un segundo comparador ni conectar directamente resultado(0) al PC.
- [ ] Crear `src/ContadorPrograma.vhd`, entidad `ContadorPrograma`: entradas `clk`, `reset`, `salto : std_logic`, `desplazamiento : std_logic_vector(31 downto 0)`; salida `pc : std_logic_vector(31 downto 0)`. Reset asíncrono activo alto pone PC=0; en flanco ascendente normal PC←PC+desplazamiento con salto=1 o PC←PC+4 con salto=0, aritmética de 32 bits. salto desconocido con reset desactivado debe dar X/fallo de simulación, no ejecutar silenciosamente PC+4. Este bloque contiene el mux de incremento, sumador y registro del dibujo final.
- [ ] Crear `src/MemoriaPrograma.vhd`, entidad `MemoriaPrograma`, generics `ARCHIVO : string := "programa.hex"`, `PALABRAS : positive := 1024`; entrada `a : std_logic_vector(31 downto 0)`, salida `instruccion : std_logic_vector(31 downto 0)`. ROM de lectura asíncrona cargada una vez mediante función impura de inicialización con `std.textio`. No usar hread de std_logic_textio ni exigir VHDL-2008: convertir cada dígito hexadecimal localmente.
- Contrato del archivo: una palabra de ocho dígitos hexadecimales por línea, mayúsculas/minúsculas aceptadas, sin prefijo `0x`; permitir líneas vacías y espacios/tabulaciones exteriores, no comentarios ni texto adicional. Las palabras sucesivas ocupan PC 0,4,8…; rellenar posiciones no suministradas con NOP `00000013`. Archivo ausente, vacío, dígito/longitud inválidos o más de PALABRAS instrucciones → assertion severity failure con nombre de archivo y número de línea cuando aplique; nunca arrancar con un programa de sustitución. Cerrar el archivo después de leerlo.
- Para fetch binario exigir dirección múltiplo de cuatro y dentro de ROM antes de indexar; fallo explícito si no, sin alias por truncación. PC desconocido → instrucción X sin conversión a entero. No soportar instrucciones comprimidas ni convertir un salto de dos bytes en otro destino.
- [ ] Crear `programa.hex` con estas diez palabras, transcripción de `DOCUMENTATION/fibonacci.s:6–19`, sin modificar ese archivo:

```text
00000513
00100593
1F400293
00100313
00B50633
00565863
00B00533
00C005B3
FE0008E3
00000063
```

**Resultado comprobable:** al liberar reset, el programa se ejecuta desde cero; tras 71 instrucciones retiradas llega a PC=0x24 con x10=233, x11=377, x12=610, x5=500 y x6=1, y permanece en la rama a sí misma. No simular un HALT que el programa no contiene.

### 4. Convertir top.bde en la interconexión completa y seleccionarlo como top

Depende de los pasos 1–3. Mantener entidades nuevas autocontenidas para que se puedan analizar antes del esquema.

- [ ] Modificar `src/top.bde` en formato existente `SCHM0102`, conservando entidad/arquitectura `top` y la página de título. Ampliar la página funcional si hace falta para mostrar PC y ROM a la izquierda, banco y ALU al centro, RAM/writeback a la derecha y Control/inmediatos/salto debajo. Mantener BancoDeRegistros U1, Control U2 y ALU U3; añadir U4=GeneradorInmediato, U5=Mux32 de ALU, U6=MemoriaDatos, U7=Mux32 de writeback, U8=LogicaSalto, U9=ContadorPrograma, U10=MemoriaPrograma. No crear una entidad Processor que oculte estos bloques.
- Crear símbolos embebidos de los módulos nuevos copiando el formato de los SYMBOL/PIN existentes; actualizar el símbolo de Control a todos sus puertos, eliminando `valida`. Cada objeto tiene ID único y `FREEID` mayor que todos; mantener concordancia entre PIN IDs, `INSTANCE.VERTEXES`, VTX, NET, BUS/WIRE y nombre/ancho del bus. Los rótulos no sustituyen conexiones. Para escalares de entrada no conducidos seguir el mecanismo de puerto inferido de la BDE existente; conectar y nombrar las redes externas `clk` y `reset`.
- Interfaz final `entity top is port(clk, reset : in std_logic); end top;`. La antigua entrada `Instruccion` desaparece: la conduce U10 internamente. No mantener modo de instrucción externa ni alias `valida`.
- Usar estas redes internas de nombre estable tanto en BDE como en su netlist, para observación de simulación:

| Red | Conexión |
|---|---|
| `pc_actual(31:0)` | U9.pc → U10.a |
| `instruccion(31:0)` | U10.instruccion → U4.instruccion; sus campos a U1/U2/U6 |
| `ad(4:0)` | instruccion(11:7) → U1.ad |
| `op1(31:0)` / `op2(31:0)` | U1.do1 / do2; a1=instr(19:15), a2=instr(24:20) |
| `op_elegida(3:0)` | U2.operacion → U3.operacion |
| `inmediato(31:0)` | U4.inmediato → U5.d0 |
| `operando_b(31:0)` | U5.y → U3.operando_b; U5.d1=op2, sel=alu_src |
| `resultado(31:0)` | U3.resultado → U6.a y U7.d1; U3.operando_a=op1 |
| `dato_memoria(31:0)` | U6.dato → U7.d0; U7.sel=alu2reg |
| `dato_escritura(31:0)` | U7.y → U1.di |
| `we` | U2.we → U1.we |
| `wem` / `mem_rd` | U2.wem/mem_rd → U6.we/re |
| `desplazamiento(31:0)` | U4.desplazamiento → U9.desplazamiento |
| `salto_tomado` | U8.salto → U9.salto; U8.comparacion=resultado(0), otras entradas de U2 |

Además: U6.di=op2 y U6.funct3=instr(14:12); U2.opcode=instr(6:0), funct3=instr(14:12), funct7=instr(31:25); U2.imm_rd→U4.imm_rd; clk→U1/U6/U9; reset→U2/U9. Conectar todas las salidas de control a los consumidores definidos, evitando entradas flotantes, múltiples conductores y la realimentación antigua ALU→U1.di que ahora debe pasar por U7.

- [ ] Registrar las seis nuevas fuentes en `[Files]` y `[Files.Data]` de `processor.adf`, con el mismo patrón que las existentes. Conservar `[file_out:/top.bde]` apuntando a `compile/top.vhd`; no añadir `src/top.vhd` ni un segundo top activo. Poner en `compilation.order`, en este orden exacto: `.\src\BancoDeRegistros.vhd`, `.\src\ALU.vhd`, `.\src\control.vhd`, `.\src\GeneradorInmediato.vhd`, `.\src\Mux32.vhd`, `.\src\MemoriaDatos.vhd`, `.\src\LogicaSalto.vhd`, `.\src\ContadorPrograma.vhd`, `.\src\MemoriaPrograma.vhd`, `.\src\top.bde`.
- [ ] Cambiar `[View]` de `compile.cfg` a `Entity=top`, `Architecture=top`, manteniendo TopLevelType=1 y registrando las fuentes nuevas como habilitadas; no falsificar marcas de tiempo/estados de compilación. Cambiar la información de jerarquía de `processor.adf` que nombra al banco por `top|top|0`. No editar workspace ni library.cfg fuera de la carpeta permitida, ni modificar bibliotecas binarias/mgf/cachés a mano.
- [ ] Sincronizar `compile/top.vhd` con la interconexión anterior. Con Active-HDL disponible, regenerarlo desde top.bde. En este Linux, donde no hay Active-HDL/Wine, escribir la instantánea estructural equivalente en ese mismo archivo para poder simular, identificándola honestamente como instantánea portable y no como salida recién generada por Bde2Vhdl. La BDE sigue siendo fuente del proyecto y la verificación nativa de abajo deberá regenerarla antes de afirmar compatibilidad nativa comprobada.

**Resultado comprobable:** el top portable elabora con todos sus componentes vinculados y ejecuta el programa; en Active-HDL, al regenerar desde la BDE, no reaparece `valida`, no se reintroduce Instruccion como entrada y se mantiene la misma interconexión.

## Archivos y anclas críticas

- `src/top.bde:374–528,530–1193`: símbolo antiguo de Control y página funcional; el formato usa referencias de IDs para conectividad, no solo coordenadas/nombres.
- `compile/top.vhd:25–64,78–131`: interfaz antigua y declaración `valida` desfasada; punto de corte para la nueva instantánea.
- `processor.adf:28–49`: selección de jerarquía, registro de fuentes y relación BDE→VHDL generado.
- `compile.cfg:1–4,25–30`: top actualmente incorrecto y carácter generado de la netlist.
- `DOCUMENTATION/BancoDeRegistros.vhd`: referencia no UTF-8 que fija la excepción x28/x29; no reemplazarla por un banco RV32I genérico.

## Verificación

### Infraestructura y comandos exactos

Crear bajo `sim/` solamente infraestructura de simulación: `tb_unidades.vhd`, `tb_top.vhd` y `verificar.py`. El primero prueba unidades mediante sus puertos, con assertions sobre resultados/estado; el segundo instancia `work.top(top)`, reloj de 20 ns, reset alto durante los primeros 40 ns, y reloj hasta 20 us. Usar VHDL-93 y terminar por `--stop-time`, sin `std.env.stop`. `verificar.py` genera los programas de regresión de campos R/I/S/B y los archivos de casos dentro de `sim/work/`, invoca GHDL, captura errores y verifica la traza VCD; no incorporar un ensamblador general ni depender de RARS. Registrar fixtures y resultados esperados, no pruebas de texto fuente o de copias de conexiones.

Directorio de ejecución: `PROCESSOR/processor/`. Comando de aceptación Linux:

```sh
python3 sim/verificar.py
```

El runner usa preferentemente `ghdl` de PATH; si no está, usa el ejecutable observado `.verification/tools/usr/bin/ghdl-mcode`, con `LD_LIBRARY_PATH=<ruta absoluta>/.verification/tools/usr/lib/x86_64-linux-gnu` y `GHDL_PREFIX=<ruta absoluta>/.verification/tools/usr/lib/ghdl/mcode/vhdl`. La copia `.tools/root/usr/bin/ghdl-mcode` está vacía: no usarla. Esta sesión comprobó únicamente `--version` del ejecutable usable: GHDL 4.1.0 / GNAT 13.3.0; no compiló ni simuló por estar en modo de planificación.

Internamente el runner crea una biblioteca aislada `sim/work/lib` y ejecuta equivalentes de estos comandos, con rutas absolutas para no depender del cwd de cada caso:

```text
ghdl -a --std=93 --work=processor --workdir=<lib> src/BancoDeRegistros.vhd src/ALU.vhd src/control.vhd src/GeneradorInmediato.vhd src/Mux32.vhd src/MemoriaDatos.vhd src/LogicaSalto.vhd src/ContadorPrograma.vhd src/MemoriaPrograma.vhd compile/top.vhd sim/tb_unidades.vhd sim/tb_top.vhd
ghdl -e --std=93 --work=processor --workdir=<lib> tb_unidades
ghdl -r --std=93 --work=processor --workdir=<lib> tb_unidades --assert-level=error --stop-time=20us
ghdl -e --std=93 --work=processor --workdir=<lib> tb_top
ghdl -r --std=93 --work=processor --workdir=<lib> tb_top --assert-level=error --stop-time=20us --vcd=top.vcd
```

Para cada programa completo, cwd=`sim/work/<caso>/`, con su entrada llamada exactamente `programa.hex`; la ROM por defecto no necesita un generic nuevo en top. Copiar el ejemplo raíz para el caso Fibonacci sin sobrescribirlo. Salida exitosa del runner: `PASS unidades`, `PASS fibonacci`, `PASS instrucciones`, `PASS memoria`, `PASS saltos`, `PASS errores_rom`, `PASS limites_memoria`, código de salida 0. Una assertion inesperada o discrepancia de estado da código no cero. Los casos negativos requieren fallo de simulación y diagnóstico de la causa, no solo código distinto de cero.

Todos los programas de regresión válidos generados por el runner deben terminar en `BEQ x0,x0,0`, para que la simulación hasta 20 us no avance fuera del programa después de completar las comprobaciones. El caso instrucciones debe incluir al menos una ejecución válida de cada instrucción R/I; los otros casos completan L/S/B. El intérprete debe observar también las constantes x28/x29 desde los flancos de reset y la conservación de RAM al reiniciar PC.

### Comprobaciones de nuevo comportamiento

1. **Unidades R/I:** cubrir las 19 instrucciones, no solo selectores del decoder. Ejemplos obligatorios: ADD FFFFFFFF+1→0; SUB 0−1→FFFFFFFF; SLT(80000000,7FFFFFFF)→1 y SLTU con los mismos patrones→0; SRL(80000000,31)→1 frente a SRA→FFFFFFFF; shift R por 32→sin cambio por usar cinco bits; shift inmediato 0 y31. ADDI(16,−32)→FFFFFFF0; XORI(0000000F,−1)→FFFFFFF0; ANDI(FFFFFFFF,−2048)→FFFFF800; SLTIU(00000800,−1)→1. Probar inmediatos −2048/2047 sin restringir erróneamente funct7, y rechazar funct7 reservado en shifts/R. SEQ igualdad/desigualdad devuelve exactamente 1/0.
2. **Banco existente:** x0 permanece cero tras intento de escritura; escritura/lectura en ambos puertos y sin cambios con we=0; tras reloj x28/x29 conservan DEADBEEF/CAFEBABE aun al intentar escribirlos. Inicializar mediante instrucciones/puerto antes de leer cualquier otro registro: no afirmar que arrancan en cero.
3. **Inmediatos:** casos I/S −2048 y2047; B −4096,−16,0,+16,+4094 con todos sus campos reordenados, incluidos instr(7) e instr(31); ninguna segunda multiplicación por dos. Verificar los mux con ambos valores y X.
4. **Datos:** SW 80FF7F01 a32 → LBU a32=1, a33=127, a34=255, a35=128; LB a34=FFFFFFFF y a35=FFFFFF80; LH a34=FFFF80FF; LHU a34=000080FF; LW a32=80FF7F01. SB AA a33 → LW a32=80FFAA01. SH BEEF a35 cruza palabra → LHU a35=BEEF y bytes a34/a37 sin cambio. SW no alineado a33 seguido de LW a33 recupera exactamente la palabra. Probar también dirección efectiva base36+offset−4. Capturar resultados antes/después del flanco para demostrar escritura síncrona y carga asíncrona. Comprobar último byte4095, última palabra completa4092, y que un SW a4093 falla antes de guardar un byte; dirección FFFFFFFF no se convierte a integer ni aliasa.
5. **Ramas:** para cada una de las seis instrucciones ejecutar un caso tomado y uno no tomado; igualdad para BGE/BGEU, y FFFFFFFF frente a1 para distinguir firmado/sin signo. Un SLT/SLTU R que produce1 y una ADD que produce un resultado impar deben avanzar PC+4, no saltar. Una rama a+16 sale desde PC actual; bucle a−16 vuelve al origen; BEQ x0,x0,0 permanece. Stores/branches nunca escriben rd, y codificaciones inválidas no escriben banco/RAM ni saltan; PC continúa+4. Reset durante un store suprime el store y vuelve PC a0 sin borrar RAM.
6. **Programas completos y prueba real:** parsear la VCD de `tb_top/uut` por nombres de redes del paso4, no por IDs VCD fijos. En cada flanco de subida fuera de reset, usar los valores asentados antes del flanco para observar instrucción/PC y el writeback (`we`,`ad`,`dato_escritura`); mantener un scoreboard de registros con la excepción x28/x29. Comparar PC, cada escritura de registro y las operaciones de memoria frente a un intérprete de referencia de las 33 instrucciones de este plan; no derivar los resultados esperados de la salida de Control. El scoreboard no lee registros indeterminados. Al acabar comprobar Fibonacci: llegada a0x24 tras71 instrucciones, x10=233/x11=377/x12=610/x5=500/x6=1/x0=0, luego por lo menos cinco ciclos estables en0x24. Los programas instrucciones/memoria/saltos deben ejecutar colectivamente las33 instrucciones y confirmar los casos anteriores, además de las pruebas unitarias; no basta que el HDL compile.
7. **ROM y errores:** programa hexadecimal válido en minúsculas/mayúsculas y con líneas vacías/espacios; leer primera/última palabra y NOP en posición no suministrada. Casos aislados de archivo ausente, vacío, dígito G, palabra corta/larga, archivo sobre capacidad y fetch binario fuera de rango/no alineado deben fallar con diagnóstico. Las direcciones desconocidas durante inicialización no provocan conversiones numéricas ni escrituras espurias. Cada caso negativo corre separado para que el primer fallo no oculte los demás.

### Comprobación nativa Active-HDL

Si Active-HDL está disponible en el entorno de ejecución, abrir el workspace existente, activar el diseño processor, abrir `src/top.bde` y compilar/regenerar desde el esquema después de compilar sus componentes. Seleccionar `top(top)` como top del diseño, no el banco. Con cwd del diseño y `programa.hex` presente, estimular reset=1 y reloj20ns, liberar reset a40ns, simular al menos2us; observar pc_actual, instruccion, we/ad/dato_escritura y salto_tomado, y el estado final Fibonacci. Ejecutar también tb_top contra la netlist regenerada y volver a aplicar el verificador de traza. Guardar evidencia de la apertura del esquema, componentes vinculados y simulación nativa; no confundir compilar la instantánea portable con compilar la BDE.

Si Active-HDL no está accesible, completar todos los cambios y la prueba GHDL, comprobar en memoria que la BDE no tiene IDs/referencias inexistentes ni pines sin conectar fuera de clk/reset, y entregar explícitamente: «Simulación portable verificada; apertura, regeneración y compilación nativas de top.bde en Active-HDL no ejercidas en este entorno». No inventar un log Bde2Vhdl, instalar un sustituto, ni declarar comprobada una superficie que no se pudo ejecutar.

## Supuestos y contingencias

- **Confirmado por el usuario:** carga de programa por archivo hexadecimal. Cambiar el contenido de `programa.hex` y reiniciar la simulación cambia el programa sin editar RTL; reset no recarga el archivo.
- **Decisión por falta de dimensiones en los PDF:** ROM1024 palabras y RAM4096 bytes, ambas con generic para tamaño; PC y direcciones siguen siendo de32 bits. Little-endian explícito porque los dibujos no etiquetan inequívocamente cada carril de byte. Si el usuario exige otra capacidad, cambiar los generics y las comprobaciones de límite, no truncar direcciones.
- **Fidelidad al material suministrado:** conservar x28/x29 constantes; no generalizarlos a registros escribibles ni inicializar los demás. El reset nuevo reinicia PC e inhibe efectos durante reset, pero no promete borrar banco/RAM.
- **Entorno:** si falta el GHDL de PATH usar la distribución local funcional indicada. Si esa distribución falta en el momento de ejecutar, buscar un GHDL/Active-HDL ya disponible antes de concluir bloqueo; no instalar dependencias ni escribir fuera de PROCESSOR/processor sin autorización. La ausencia de Active-HDL tiene la contingencia y el límite de evidencia descritos en Verificación.
