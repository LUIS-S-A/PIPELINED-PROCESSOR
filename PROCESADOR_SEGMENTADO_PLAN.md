# Procesador segmentado VHDL-93 — plan de implementación

## Contexto

Convertir el monociclo existente a cinco etapas IF/ID/EX/MEM/WB, con forwarding, pausa carga-uso y ramas resueltas en EX, conservando su ISA, `clk`, `reset`, `programa_sel` y los resultados de Fibonacci/Collatz. Entregar el esquema Active-HDL realmente conectado, su representación estructural sincronizada, nombres descriptivos en español y pruebas de resultados y temporización. Preparar una demostración que seleccione instrucciones hexadecimales antes de inicializar cada simulación y muestre dos resultados distintos en RAM con la misma biblioteca compilada y el mismo esquema.

**Destino real descubierto:** `PROCESADOR/processor`; `PROCESSOR/Mi equipo2/processor` no existe en este checkout. `DOCUMENTATION/Otro equipo` se consulta como referencia y no se modifica. Este documento contiene el diseño y el plan completos; no depende de otra especificación ni de la conversación.

**Tecnología:** VHDL-93, `ieee.std_logic_1164`, `ieee.numeric_std`, `std.textio`; Python 3 para las herramientas existentes y la selección/conversión. No instalar toolchains ni ampliar la ISA. No hay LSP configurado; resolver referencias con búsquedas en fuentes, bancos, manifiestos y BDE. Ejecutar las comprobaciones después de terminar todos los cambios, no entre ediciones.

## Hallazgos que condicionan la implementación

- `src/control.vhd` admite ADD/SUB/SLL/SLT/SLTU/XOR/SRL/SRA/OR/AND; ADDI/SLLI/SLTI/SLTIU/XORI/SRLI/SRAI/ORI/ANDI; LB/LH/LW/LBU/LHU; SB/SH/SW; BEQ/BNE/BLT/BGE/BLTU/BGEU. Las codificaciones no reconocidas no producen efectos. No admite LUI/AUIPC/JAL/JALR, extensiones M/C, CSR ni llamadas al sistema.
- `src/bancoderegistros.vhd` lee combinacionalmente y escribe en flanco ascendente, sin reset. x0 lee cero; en cada flanco se imponen x28=`DEADBEEF` y x29=`CAFEBABE`, incluso frente a intentos de escritura. Los demás registros no tienen inicialización.
- `src/memoriadatos.vhd` tiene 4096 **bytes**, little-endian, lectura combinacional y escritura ascendente. Reset no borra RAM ni registros generales. `0x100` es `ram(256..259)`, no el índice de palabra 256.
- `src/generadorinmediato.vhd` construye solamente el desplazamiento B, con el cero inferior ya incorporado. `src/memoriaprograma.vhd` ya contiene un lector hexadecimal VHDL-93 validado por inspección, pero está deshabilitado y desconectado del diseño activo.
- `compile/top.vhd` se declara honestamente instantánea portable, no salida nativa recién regenerada. `src/top.bde` usa `SCHM0102`, símbolos embebidos, pines, VTX, NET, BUS/WIRE y BUSTAPS reales. No hay ejemplos locales de serialización de genéricos BDE; **no introducir genéricos superiores ni asociaciones BDE inventadas**.
- `sim/verificar.py` reutilizable: oráculos matemáticos, codificadores I/S/B, lector VCD asentado, fixtures de ramas/reset y auditoría de RAM por cargas físicas. Su comparación una-instrucción-por-flanco y su contrato U1–U19 son monociclo y deben sustituirse. `Architecture.retire` también necesita respetar escrituras ignoradas a x28/x29.
- Solo Python apareció en PATH en la consulta de herramientas. Hay GHDL local en `.verification/usr/bin/ghdl-mcode`; el runner existente configura sus bibliotecas. No se ejecutaron pruebas durante la planificación. Active-HDL/Bde2Vhdl/Wine no aparecieron en PATH: no afirmar validación nativa sin haberla realizado.

## Enfoque

### 1. Migrar los nombres del proyecto real sin cambiar sus convenciones nativas

- [ ] Mover `PROCESADOR/processor` a `PROCESADOR/procesador`, `src` a `fuentes` y `sim` a `simulacion`. Las rutas siguientes se expresan respecto de `PROCESADOR/procesador` después de esos movimientos. Mantener `compile/`: es la carpeta nativa del HDL generado por Active-HDL, no un nombre ambiguo que deba traducirse.
- [ ] Aplicar la tabla a archivos y entidades, migrando todos los consumidores en el mismo corte. Mantener los nombres de arquitecturas existentes salvo el superior, que será `ProcesadorSegmentado(Estructural)`. No dejar aliases, wrappers de compatibilidad ni copias activas de las entidades antiguas.

| Archivo anterior bajo `src/` | Archivo nuevo bajo `fuentes/` | Entidad final |
|---|---|---|
| `alu.vhd` | `ALU.vhd` | `ALU` |
| `bancoderegistros.vhd` | `BancoDeRegistros.vhd` | `BancoDeRegistros` |
| `concatenador.vhd` | `ConcatenadorInmediato.vhd` | `ConcatenadorInmediato` |
| `control.vhd` | `Control.vhd` | `Control` |
| `generadorinmediato.vhd` | `GeneradorDesplazamientoSalto.vhd` | `GeneradorDesplazamientoSalto` |
| `logicasalto.vhd` | `ControlFlujo.vhd` | `ControlFlujo` (ampliación funcional del paso 4) |
| `memoriaprograma.vhd` | `MemoriaPrograma.vhd` | `MemoriaPrograma` |
| `memoriadatos.vhd` | `MemoriaDatos.vhd` | `MemoriaDatos` |
| `moduloMemoriaFibonacci.vhd` | `MemoriaFibonacci.vhd` | `MemoriaFibonacci` |
| `moduloMemoriaCollatz.vhd` | `MemoriaCollatz.vhd` | `MemoriaCollatz` |
| `mux32.vhd` | `Mux32.vhd` | `Mux32` |
| `mux5.vhd` | `SelectorInmediato.vhd` | `SelectorInmediato` |
| `muxsalto.vhd` | `SelectorIncrementoPC.vhd` | `SelectorIncrementoPC` |
| `sumadorpc.vhd` | `SumadorPC.vhd` | `SumadorPC` |
| `contadorprograma.vhd` | `ContadorPrograma.vhd` | `ContadorPrograma` |
| `signExtension.vhd` | `ExtensorSigno.vhd` | `ExtensorSigno` |
| `top.bde` | `ProcesadorSegmentado.bde` | `ProcesadorSegmentado` |

Además: `compile/top.vhd` → `compile/ProcesadorSegmentado.vhd`; `sim/tb_top.vhd` → `simulacion/BancoPruebasProcesador.vhd`, entidad `BancoPruebasProcesador`; `sim/tb_unidades.vhd` → `simulacion/BancoPruebasUnidades.vhd`, entidad `BancoPruebasUnidades`. Conservar `simulacion/verificar.py` y su función. Los nuevos archivos del plan se nombran explícitamente en sus pasos.

- [ ] Conservar biblioteca lógica `processor`, `processor.adf`, `PROCESSOR_v3.aws`, `projlib.cfg` y los nombres de sus configuraciones: traducir sus rutas, no romper el formato de Active-HDL. Actualizar `PROCESADOR/PROCESSOR_v3.aws` a `processor=.\procesador\processor.adf`, `PROCESADOR/library.cfg` a `processor = ".\procesador\processor.lib"`, los documentos de `PROCESSOR_v3.wsp/.wsw` y `procesador/processor.wsp`; usar rutas relativas a su workspace/diseño, no `C:\My_Designs\…` ni rutas absolutas Linux. Mantener los identificadores `lib:\VHDL\processor\…` que no sean rutas físicas obsoletas.
- [ ] Actualizar todas las entradas de `processor.adf`, `compile.cfg`, `compilation.order`, bancos, fixture compiler y scripts. En ADF: `HierarchyInformation=ProcesadorSegmentado|Estructural|0`, salida `[file_out:/ProcesadorSegmentado.bde]` → `/\compile\ProcesadorSegmentado.vhd=-1`. En `compile.cfg`: superior nuevo y salida con `Generated=TRUE`. No editar a mano índices `.LIB/.mgf`, historiales, binarios ni resultados de simulaciones antiguas; no tratarlos como evidencia nueva. Conservar `top.bak` como respaldo histórico, fuera de la lista activa.

### 2. Dar a cada instrucción sus datos/control y cubrir WB→ID

- [ ] Conservar la tabla y polaridades de `Control`, añadiendo salidas `usa_rs1, usa_rs2 : out std_logic`. Inicializarlas a cero y activarlas **solo al reconocer una codificación admitida**: rs1 para R/I/cargas/stores/ramas; rs2 para R/stores/ramas. Mantener `alu_src=1` para segundo operando de registro, `alu2reg=1` para resultado ALU y `imm_rd=1` para inmediato S/B. `imm_rd` termina en ID: no transportarlo a etapas que no lo usan.
- [ ] Reutilizar en ID `SelectorInmediato` + `ConcatenadorInmediato` + `ExtensorSigno` para I/S y `GeneradorDesplazamientoSalto` para B, sin volver a desplazar este último. La instrucción que alimenta al banco, decoder e inmediatos es la de IF/ID, no la que sale de ROM en IF.
- [ ] Añadir bypass combinacional a ambos puertos de `BancoDeRegistros`: x0 sigue leyendo cero; una escritura WB coincidente sustituye al dato almacenado únicamente si `we='1'`, la dirección es binaria y el destino no es x0/x28/x29. Para x28/x29 mantener la lectura del banco y su imposición en cada flanco tal como existe; no reenviar el intento de escritura. No inicializar ni añadir reset al resto del banco.
- [ ] Crear `fuentes/RegistrosSegmentacion.vhd`, con cuatro entidades `RegistroIFID`, `RegistroIDEX`, `RegistroEXMEM`, `RegistroMEMWB`, arquitecturas `Secuencial`. No existe registro de etapa equivalente. Usar puertos ordinarios, no records públicos ni buses de control empaquetados opacos; repetir contexto IEEE para cada unidad VHDL del archivo.

Todos tienen `clk, reset : in std_logic`; reset asíncrono alto pone a cero válidos, datos y controles. Para cada campo de la tabla, usar puertos `<campo>_entrada`/`<campo>_salida` del tipo indicado, salvo la validez de IF/ID descrita abajo.

| Registro | Campos transportados | Control adicional |
|---|---|---|
| IF/ID | `pc`, `instruccion` de 32 bits; salida `valida_salida : std_logic` | Entradas `habilitar, descartar : std_logic`. Prioridad reset → descartar → habilitar. Al habilitar un fetch válido normal, validez=1; si no se habilita, retener todo. No necesita entrada de validez constante. |
| ID/EX | `valida`; `pc`, `op1`, `op2`, `inmediato`, `desplazamiento` de 32 bits; `rs1`, `rs2`, `rd` de 5; `funct3` de 3; `operacion` de 4; escalares `we`, `alu_src`, `alu2reg`, `wem`, `mem_rd`, `branch`, `br_neg` | Entrada `burbuja : std_logic`. Reset o burbuja vacían datos/controles/validez; en otro caso registrar todas las entradas. |
| EX/MEM | `valida`; `resultado`, `dato_almacenar` de 32 bits; `rd` de 5; `funct3` de 3; escalares `we`, `alu2reg`, `wem`, `mem_rd` | Avanza en cada flanco, incluso durante pausa o descarte de instrucciones más jóvenes. |
| MEM/WB | `valida`; `resultado`, `dato_memoria` de 32 bits; `rd` de 5; escalares `we`, `alu2reg` | Avanza en cada flanco, incluso durante pausa o descarte. |

Los campos escalares son `std_logic`; los demás, `std_logic_vector(N-1 downto 0)`. `valida` de los tres últimos registros usa el par de puertos normal. No transportar PC/instrucción completos a MEM/WB solo para facilitar el test: reconstruir su identidad en el scoreboard.

### 3. Reenviar resultados y detener únicamente dependencias reales de cargas

- [ ] Crear `fuentes/UnidadReenvio.vhd`, entidad `UnidadReenvio(Combinacional)`. No hay unidad equivalente. Entradas: `rs1_ex, rs2_ex, rd_mem, rd_wb` de 5 bits; `op1_ex, op2_ex, resultado_mem, dato_escritura_wb` de 32 bits; `valida_mem, we_mem, mem_rd_mem, valida_wb, we_wb : std_logic`. Salidas: `op1_reenviado, op2_reenviado` de 32 bits.
- [ ] Resolver cada operando independientemente. Un productor debe ser válido, escribir y tener destino distinto de 0/28/29. Elegir primero EX/MEM si no es carga y coincide; después MEM/WB; en otro caso el operando ID/EX. El valor de WB es el dato **posterior al mux ALU/RAM**, no siempre la ALU. Nunca reenviar la dirección calculada por una carga. La interdependencia carga-consumidor que impediría disponer del productor más reciente la excluye la detección de riesgos.
- [ ] Conectar `op1_reenviado` a la ALU. Conectar `op2_reenviado` al segundo registro de la ALU antes de seleccionar inmediato, y a `dato_almacenar_entrada` de EX/MEM independientemente de `alu_src`. Las ramas comparan estos mismos operandos en la ALU reutilizada; no crear un comparador sin forwarding.
- [ ] Crear `fuentes/DeteccionRiesgos.vhd`, entidad `DeteccionRiesgos(Combinacional)`. Entradas: `valida_id, usa_rs1_id, usa_rs2_id, valida_ex, we_ex, mem_rd_ex : std_logic`; `rs1_id, rs2_id, rd_ex` de 5 bits. Salida `pausa : std_logic`. No hay equivalente existente.
- [ ] `pausa=1` exactamente cuando ID y EX son válidas, EX es carga que escribe un destino no protegido y una fuente realmente usada de ID coincide. Esto incluye base y dato de store, ambas fuentes de rama y todas las cargas admitidas. Los bits de inmediato que ocupan la posición rs2 no son una fuente. Loads a x0/x28/x29 no bloquean a sus consumidores. Política elegida: load→store también pausa **un ciclo**; no introducir bypass tardío MEM→MEM.

### 4. Resolver PC, descartes y efectos en sus etapas correctas

- [ ] Añadir `habilitar : in std_logic` a `ContadorPrograma`, sin default de compatibilidad. Mantener reset asíncrono a cero y el diagnóstico existente de reset indeterminado; con reset desactivado actualizar solo cuando habilitar=1. Migrar su instancia y el banco de unidades.
- [ ] Ampliar el antiguo `LogicaSalto` en `fuentes/ControlFlujo.vhd`, entidad `ControlFlujo(Combinacional)`. Entradas de 32 bits: `pc_if, pc_ex, desplazamiento_ex`; escalares de entrada: `reset, pausa, valida_ex, branch_ex, br_neg_ex, comparacion_ex, valida_mem, wem_mem, mem_rd_mem, valida_wb, we_wb`. Salida de 32 bits: `pc_siguiente`; salidas escalares: `salto_tomado, habilitar_pc, descartar, burbuja_ex, escribir_registro, escribir_memoria, leer_memoria`.
- [ ] Calcular la redirección efectiva con `valida_ex AND branch_ex AND (comparacion_ex XOR br_neg_ex)`, inhibida por reset; `comparacion_ex` viene de `resultado_ex(0)`. Dentro de este módulo reutilizar `Mux32` para base PC_IF/PC_EX, `SelectorIncrementoPC` para 4/desplazamiento_EX y `SumadorPC` para la suma modular. Ambos selectores usan la decisión efectiva, **no** el mero opcode de rama. Así la rama tomada usa PC de su instrucción en EX; la no tomada usa PC_IF+4.
- [ ] Prioridad de control: reset → salto tomado → pausa → avance. `habilitar_pc` permite la redirección aunque haya pausa; en pausa sin salto es cero. `descartar` se activa por salto tomado y vacía IF/ID; `burbuja_ex` por salto tomado o pausa y vacía la siguiente entrada ID/EX. Conectar el mismo habilitar a IF/ID y PC. No congelar EX/MEM ni MEM/WB.
- [ ] Habilitar escritura de banco solo con reset=0, `valida_wb` y `we_wb`; escritura RAM solo con reset=0, `valida_mem` y `wem_mem`; lectura RAM solo con reset=0, `valida_mem` y `mem_rd_mem`. Esto impide efectos de instrucciones descartadas y de controles residuales durante reset.
- [ ] Mantener ALU y RAM funcionalmente reutilizadas. RAM toma dirección, `funct3` y dato de **EX/MEM**; su salida se captura en MEM/WB. El mux WB toma resultado/dato **MEM/WB**, su destino es `rd_wb`. No usar campos de la instrucción IF/ID para un efecto MEM/WB.

### 5. Seleccionar un archivo antes de cada simulación, conservando las ROM

Esta modalidad fue elegida por el usuario: comando previo, no un genérico nuevo en el esquema. El superior conserva exactamente sus tres puertos y no añade entrada externa ni generic de selección.

- [ ] Adaptar `MemoriaPrograma`: genéricos finales `ARCHIVO_SELECCION : string := "programa_seleccionado.txt"` y `PALABRAS : positive := 1024`; puertos `a : in std_logic_vector(31 downto 0)`, `programa_sel : in std_logic`, `instruccion : out std_logic_vector(31 downto 0)`. El antiguo genérico `ARCHIVO` desaparece, pues no hay consumidores activos que deban conservarlo. Usar defaults de los genéricos en su instancia BDE, como ya sucede con BYTES de RAM.
- [ ] Leer `ARCHIVO_SELECCION` una sola vez durante la inicialización. `file_open_status=name_error` o ninguna línea no vacía significa ROM internas (`programa_sel=0` Fibonacci, =1 Collatz); informar esa modalidad, sin afirmar que `name_error` distingue por sí solo todos los errores del sistema operativo. Una única línea no vacía contiene la ruta literal, sin comillas, del programa externo; admitir espacios internos. Rechazar varias líneas no vacías y estados de apertura distintos de `open_ok`/`name_error`. No buscar configuraciones en carpetas ascendentes. El selector previo debe comprobar y mostrar la ubicación creada: si se eligió un programa, esa selección debe abrirse correctamente antes de la exposición.
- [ ] Reutilizar `cargar`, `hexadecimal`, la validación de direcciones y los diagnósticos existentes para el archivo elegido. No abrir un archivo externo cuando no se ha elegido uno. Una ruta externa seleccionada pero inexistente/vacía/inválida debe fallar, nunca volver silenciosamente a una ROM interna. Configuración e instrucciones admiten finales LF/CRLF; recortar espacios/tabulaciones exteriores y CR final. Instrucciones: ocho hexadecimales, sin `0x` ni comentarios; líneas vacías permitidas; palabras sucesivas en PC=0,4,8…; resto NOP `00000013`.
- [ ] La selección leída por TextIO no es una condición estática de VHDL: **no usarla como condición `if generate`**. Inicializar constantes mediante funciones impuras: ruta seleccionada y contenido (el cargador retorna NOP sin abrir programa cuando la ruta está vacía). Instanciar ambas ROM internas dentro de `MemoriaPrograma`, con dirección real solamente en modo interno y dirección cero en modo externo, para que sus assertions de límite 1020 no impidan ejecutar programas externos más largos. Seleccionar combinacionalmente salida interna/externa; en modo externo `programa_sel` no interviene. Conservar las palabras de las dos ROM exactamente.
- [ ] Emitir una nota al inicializar: `MemoriaPrograma: usando ROM internas` o `MemoriaPrograma: cargando <ruta>`. Reset vacía el pipeline y pone PC=0, pero no relee archivos; para cambiar programa hay que **terminar la simulación e inicializar una nueva**, no solo aplicar reset.
- [ ] Crear `simulacion/seleccionar_programa.py`, interfaz `python3 seleccionar_programa.py ARCHIVO_HEX [--directorio-simulacion DIR]` y alternativa excluyente `--rom [--directorio-simulacion DIR]`. No existe selector equivalente. DIR por defecto es el cwd; exigir que exista. Para archivo, resolver ruta absoluta, comprobar que es archivo legible y guardar esa ruta en `DIR/programa_seleccionado.txt`; `--rom` guarda selección vacía. Un error termina no cero sin reemplazar una selección previa correcta. Imprimir la ruta del archivo de selección creado y recordar que Active-HDL debe inicializar desde ese mismo directorio. No copiar programas a VHDL ni modificar el proyecto/esquema.
- [ ] Crear `simulacion/convertir_bin_a_hex.py`, interfaz `python3 convertir_bin_a_hex.py ENTRADA.bin SALIDA.hex`. Interpretar cada grupo de cuatro bytes en little-endian como una instrucción de 32 bits y escribir ocho dígitos mayúsculos por línea, en el mismo orden. Rechazar entrada vacía o tamaño no múltiplo de cuatro antes de escribir la salida. No invertir el orden de instrucciones. Ejemplo de conversión verificable: bytes `93 00 00 10 13 01 A0 02` → líneas `10000093` y `02A00113`.
- [ ] Crear estos dos programas de demostración en `simulacion/programas/`, incluyendo un LW de auditoría real de RAM y una rama terminal a sí misma:

| Archivo | Líneas hexadecimales en orden | Resultado |
|---|---|---|
| `Demo42.hex` | `10000093`, `02A00113`, `0020A023`, `0000A183`, `00000063` | SW 42 en dirección byte 0x100; LW posterior deja x3=42 |
| `Demo84.hex` | `10000093`, `01500113`, `00211113`, `0020A023`, `0000A183`, `00000063` | SLLI convierte 21 en 84; SW en 0x100 y LW deja x3=84 |

- [ ] Crear `DEMOSTRACION.md` dentro del proyecto real, con la tabla de renombrados, comandos exactos de selección/conversión y apertura/observación nativas del paso de verificación. Para ELF, documentar la extracción externa de `.text` con `riscv32-unknown-elf-objcopy -O binary -j .text programa.elf programa.bin` (usar el prefijo equivalente instalado) y luego el conversor. El programa debe estar enlazado para arrancar en dirección 0, sin instrucciones comprimidas ni datos/runtime que dependan de un cargador inexistente. `-march=rv32i` **no garantiza** esta ISA parcial: revisar desensamblado, no usar x28/x29 como registros escribibles ni asumir SP inicializado. No prometer compilar C arbitrario; el compilador es externo y el usuario restringe la exposición a las instrucciones soportadas.

### 6. Conectar el esquema y su VHDL estructural, no un dibujo decorativo

Depende de las interfaces anteriores. Los pasos 3 y 5 son independientes tras fijar los nombres; un único integrador controla BDE, netlist y manifiestos.

- [ ] Modificar y renombrar el BDE existente, conservando `SCHM0102` y su formato conocido. Cabecera `#ENTITY="ProcesadorSegmentado"`, `#ARCHITECTURE="Estructural"`. Dibujar cinco columnas IF/ID/EX/MEM/WB, los cuatro registros verticales entre ellas y retornos de reenvío/pausa/descarte identificados, sin cruzar textos y bloques. Los bloques siguientes son instancias reales visibles:
  - IF: `ContadorPC:ContadorPrograma`, `MemoriaInstrucciones:MemoriaPrograma`, `RegistroIFID:RegistroIFID`.
  - ID: `BancoRegistros:BancoDeRegistros`, `Decodificacion:Control`, `SelectorInmediato:SelectorInmediato`, `ConcatenadorInmediato:ConcatenadorInmediato`, `ExtensorSigno:ExtensorSigno`, `GeneradorDesplazamientoSalto:GeneradorDesplazamientoSalto`, `RegistroIDEX:RegistroIDEX`.
  - EX: `Reenvio:UnidadReenvio`, `Riesgos:DeteccionRiesgos`, `SelectorOperandoALU:Mux32`, `UnidadALU:ALU`, `Flujo:ControlFlujo`, `RegistroEXMEM:RegistroEXMEM`.
  - MEM: `MemoriaDatos:MemoriaDatos`, `RegistroMEMWB:RegistroMEMWB`.
  - WB: `SelectorEscrituraWB:Mux32`, con retorno real al banco y al forwarding.
- [ ] Todos los pines nuevos deben tener símbolo, dirección, ancho y `INSTANCE.VERTEXES` completos; IDs únicos por ámbito y `FREEID` correcto. Conectar campos de instrucciones y `resultado_ex(0)` mediante BUSTAPS reales. Mantener terminales de entrada solo `clk`, `reset`, `programa_sel`. No añadir bloques de sentencias HDL de serialización desconocida; la lógica relacionada ya reside en módulos RTL explícitos.
- [ ] Usar nombres de redes por etapa coherentes: `pc_if`, `pc_id`, `pc_ex`, `instruccion_if`, `instruccion_id`, `valida_id/ex/mem/wb`, `op1_id/ex`, `op2_id/ex`, `op1_reenviado`, `op2_reenviado`, `operando_b_ex`, `resultado_ex`, `resultado_mem`, `resultado_wb`, `rd_ex/mem/wb`, `dato_almacenar_mem`, `dato_memoria_mem`, `dato_memoria_wb`, `dato_escritura_wb`, `we_mem/wb`, `wem_mem`, `mem_rd_mem`, `pausa`, `salto_tomado`, `descartar`, `burbuja_ex`, `habilitar_pc`, `escribir_registro`, `escribir_memoria`, `leer_memoria`. Los campos restantes siguen el mismo sufijo de etapa. Son señales reales/puertos regenerables, no aliases exclusivos de la instantánea para hacer pasar pruebas.
- [ ] Sin Active-HDL, escribir `compile/ProcesadorSegmentado.vhd` como representación estructural equivalente, marcada portable y no nativamente regenerada. Con Active-HDL disponible, regenerarla desde el BDE y usar esa salida en las pruebas; no mantener dos estructuras divergentes.
- [ ] Orden concreto en `compilation.order` y `SOURCES`: ALU, BancoDeRegistros, Control, Mux32, SelectorInmediato, ConcatenadorInmediato, ExtensorSigno, ContadorPrograma, GeneradorDesplazamientoSalto, MemoriaDatos, SelectorIncrementoPC, SumadorPC, MemoriaFibonacci, MemoriaCollatz, MemoriaPrograma, RegistrosSegmentacion, UnidadReenvio, DeteccionRiesgos, ControlFlujo, BDE superior al final. Para GHDL, sustituir el último BDE por `compile/ProcesadorSegmentado.vhd` y analizar después los bancos.

### 7. Migrar el verificador a efectos de etapas válidas

- [ ] Adaptar `simulacion/verificar.py`: `ROOT` sigue derivado del archivo; `SIM=ROOT/'simulacion'`, fuentes bajo `fuentes`, superior nuevo, y artefactos bajo `simulacion/work` como antes. Actualizar nombres de entidades, bancos, scopes y fixtures. No reutilizar bibliotecas compiladas antiguas como prueba de las fuentes nuevas.
- [ ] Conservar `mathematical`, `vcd_frames`, codificadores y los cálculos ISA admitidos del intérprete, separándolos de las señales monociclo. Corregir su validación independiente **antes de leer registros fuente**: reconocer exactamente opcode/funct3/funct7 admitidos por la tabla descubierta de `Control`. Para una codificación rechazada, avanzar PC+4 sin leer fuentes ni encolar efectos; no lanzar excepción ni interpretar stores reservados o MUL como operaciones válidas. No obtener esta validación a partir de las salidas del decoder RTL, pues el oráculo debe ser independiente. En cada flanco comprobar estado asentado anterior para EX/MEM/WB y posterior para PC/registros de etapa. Ejecutar el oráculo cuando entra una **instrucción válida en EX**, en orden; comprobar `pc_ex` frente al PC arquitectónico esperado y obtener la instrucción desde la imagen de prueba. La rama se resuelve aquí y las instrucciones anuladas nunca llegan a EX válida.
- [ ] Encolar sus efectos esperados: acceso RAM un flanco después en MEM y escritura de banco dos flancos después en WB; las burbujas también avanzan las colas. Comparar enables, destino, dirección, tamaño y valores de las señales/puertos reales. La referencia lógica puede adelantar el cálculo de registros/memoria en EX para resolver dependencias; mantener aparte el estado efectivamente comprometido y, ante reset, vaciar colas y restaurar la referencia desde ese estado conservado. x0/x28/x29 no se actualizan por escrituras ordinarias en ninguno de los estados.
- [ ] Comprobar que una pausa retiene PC e IF/ID, deja una burbuja en EX y permite avanzar MEM/WB. Contar pausas por caso, no inferirlas del tiempo total. Con salto tomado, comprobar destino desde PC_EX y descarte de las dos instrucciones secuenciales jóvenes; no exigir que PC_IF permanezca constante en un bucle terminal: oscila por la búsqueda especulativa. Detectar final por al menos cinco ejecuciones válidas de la rama terminal sin escrituras extra.
- [ ] Conservar los fixtures de las seis ramas y persistencia tras reset; actualizar sus nombres de ROM. Conservar la auditoría física de las 30/112 palabras mediante ROM de prueba en biblioteca aislada, observando las cargas en MEM y sus escrituras WB. Esos fixtures pueden compilar ROM alternativas; las **demos de selección de archivo no pueden recompilar entre programas**.
- [ ] Actualizar el contrato independiente BDE para los bloques/conexiones del paso 6 y conservar comprobaciones de IDs, geometría de pines, anchos, taps, conectividad física y un solo conductor. Añadir comparación de los `port map` de la representación estructural con las conexiones extraídas del BDE, normalizando mayúsculas y slices; el verificador actual no hace esa equivalencia. Conservar la representación SVG de la geometría real y revisarla visualmente; no confundirla con una captura de Active-HDL.
- [ ] Mantener el comando `python3 simulacion/verificar.py` como aceptación del procesador; debe producir `simulacion/work/resultados.json`, VCD, `comandos.log` y `esquema.svg`. Incluir resultados de unidades, programas originales, casos dirigidos, selector/conversor/cargador y BDE. El indicador `native_active_hdl` solo puede ser true si realmente se abrió, regeneró y compiló nativamente.

## Verificación después de la última edición

**Directorio:** `PROCESADOR/procesador`. **Comando de aceptación:** `python3 simulacion/verificar.py`. Reutilizar la resolución local de GHDL del runner, con `--std=93` y sus variables `GHDL_PREFIX`/`LD_LIBRARY_PATH`; no instalar nada. Este es el conjunto acotado del procesador modificado y sus consumidores, no una suite de componentes ajenos. Casos dirigidos/demos: máximo 2 us cada uno; unidades: 20 us; programas completos: 40 us cada uno; cambio de ROM bajo reset: dos ventanas de 40 us, límite 85 us, ajustando el estímulo antiguo que solo dejaba 20 us al segundo programa. Las pruebas deben concluir en segundos de ejecución real; no aumentar límites para ocultar fallos funcionales.

### Casos observables obligatorios

Añadir casos de integración al runner y las assertions unitarias necesarias en `BancoPruebasUnidades`; usar el banco superior y sus señales reales. Mantener los genéricos de `BancoPruebasProcesador`, `programa : natural := 0` y `cambiar : boolean := false`, y arquitectura `pruebas`. Inicializar explícitamente los registros fuente de cada programa. El primer flanco activo tras liberar reset es C1: IF en C1, ID en C2, EX en C3, MEM en C4, WB en C5 para la primera instrucción sin riesgos.

Crear `simulacion/BancoPruebasMemoriaPrograma.vhd`, entidad `BancoPruebasMemoriaPrograma` con genérico `modo : natural := 0`, arquitectura `pruebas`, sin puertos. No hay banco de esta interfaz existente. Instanciar la memoria real y conducir directamente su dirección: modo 0 comprueba un fixture de dos instrucciones `10000093`/`02A00113` en direcciones 0/4 y NOP en 8; modo 1 accede a 2, modo 2 a 4096, modo 3 conduce X y exige salida X. Los archivos/configuraciones inválidos se comprueban con el mismo banco, esperando el fallo de inicialización antes de su estímulo. Analizarlo después del superior junto con los demás bancos y registrarlo en el proyecto; el runner crea fixtures aislados bajo `simulacion/work`, sin editar fuentes productivas.

| Caso | Entrada / resultado que debe comprobarse |
|---|---|
| ADD→SUB inmediato | Preparar x11=9, x12=4, x15=3; `add x10,x11,x12; sub x14,x10,x15` → x10=13, x14=10, **0 pausas**. Añadir secuencia que requiera EX/MEM para un operando y MEM/WB para el otro. |
| Prioridad reciente | `addi x1,x0,5; addi x1,x1,7; add x2,x1,x1` → x1=12, x2=24, **0 pausas**; no usar el 5 antiguo. |
| Store, base y dato | `addi x1,x0,256; addi x2,x0,42; sw x2,0(x1)` → RAM[0x100]=42, **0 pausas**, escritura MEM C6. |
| LW→uso | Base 256 y RAM=42; `lw x10,0(x8); sub x14,x10,x15`, con x8=256 y x15=3 → x14=39, **exactamente 1 pausa**. Verificar retención IF/ID y PC, burbuja y avance de anteriores. Repetir fuente dependiente rs2. |
| LW→store/branch | Casos separados: RAM[0]=256 y x2=42, `lw x8,0(x0); sw x2,0(x8)` → RAM[256]=42; RAM[256]=42 y x8=256, `lw x10,0(x8); sw x10,4(x8)` → RAM[260]=42; misma carga con x15=42 seguida de `beq x10,x15,12` debe tomar la rama y anular sus dos jóvenes. Preparar RAM mediante stores reales del prefijo del programa. **Exactamente 1 pausa en cada caso.** |
| Fuentes aparentes/codificaciones inválidas | Tras cargar x10, `addi x14,x0,10` no usa rs2 pese a esos bits del inmediato: **0 pausas**, x14=10. En casos separados tras `lw x10,0(x8)`, ejecutar `FFFFFFFF` (opcode desconocido), `02B50533` (R/MUL no admitida), `02051513` (SLLI con funct7 inválido) y `00B54023` (store funct3=100): PC avanza, **0 pausas**, ningún efecto RAM/banco de esas palabras ni lectura arquitectónica de fuentes que no se usan. |
| WB coincide con ID | `addi x1,x0,42; nop; nop; add x2,x1,x1` → x2=84, **0 pausas**; WB del productor e ID del consumidor coinciden en C5. |
| x0/x28/x29 | Intentos ALU y cargas a registros protegidos seguidos de consumidores: cero pausas por esas escrituras; x0=0, x28=DEADBEEF, x29=CAFEBABE. Comprobar también WB→ID y ambas entradas de banco. |
| Rama tomada y descarte | `addi x1,x0,1; beq x1,x1,12; sw x1,256(x0); addi x2,x0,99; addi x2,x0,7; sw x2,260(x0)` → no hay escritura a RAM[256] ni WB de 99; RAM[260]=7. Comparación usa el resultado reciente reenviado en ambos operandos, **0 pausas**. |
| Rama no tomada | `addi x1,x0,1; beq x1,x0,8; addi x2,x0,7; sw x2,256(x0)` → RAM[256]=7, sin descarte ni pausas. Conservar las doce combinaciones de los seis tipos de rama del fixture existente. |
| Reset en vuelo | Activar reset entre flancos con escrituras pendientes: válidos y PC se vacían, ningún write durante reset; contenido ya comprometido en RAM y registros ordinarios se conserva. |
| ISA conservada | Ejecutar con valores conocidos las diez operaciones R y nueve I; mantener cargas de byte/medio/word con signo/cero, SB/SH/SW y ambas decisiones de las seis ramas, comparando resultados con el oráculo. |
| Fibonacci y Collatz | ROM originales inalteradas: stores exactos de F(0)..F(29) en bytes 0..116 (último 514229), y los 112 valores de Collatz desde 27 hasta 1 en bytes 0..444. Recargar físicamente cada palabra para comprobar RAM, no solo transacciones solicitadas. |

### Selección externa y conversión, con la misma compilación

El runner debe analizar/elaborar una vez; invocar el selector apuntando a `simulacion/work`, ejecutar una simulación nueva, cambiar solo la ruta de programa mediante el selector y ejecutar otra simulación nueva **sin órdenes de análisis/elaboración entre ambas**. Usar `Demo42.hex` y `Demo84.hex`: RAM bytes 256..259 = `2A 00 00 00` y `54 00 00 00`, respectivamente; el LW de auditoría y x3 deben devolver 42/84. Cero pausas en ambas demos. Después, `--rom` debe restaurar `programa_sel=0/1` sin exigir que exista un programa externo.

Probar selección ausente y vacía, rutas con espacios, fichero de selección con más de una ruta, archivo seleccionado ausente/vacío, longitudes 7/9, dígito inválido, `0x`, exceso de 1024 instrucciones, LF/CRLF, minúsculas/mayúsculas, líneas vacías y relleno NOP. Para fetch externo: dirección 2 falla por alineación, 4096 falla por rango con 1024 palabras y un PC con metavalores devuelve X sin convertirlo. El caso que supera la ROM interna contiene `40000063` en índice 0 (BEQ +1024), NOP en índices 1–255 y las cinco palabras de Demo42 en índices 256–260: debe ejecutar desde PC=1024, guardar/recargar 42 en RAM[256] sin assertions de las ROM internas y sin pausas. Comprobar conversión little-endian del ejemplo del paso 5 y errores vacío/tamaño incompleto. Los errores esperados deben devolver no cero y el diagnóstico correspondiente; no aceptarlos como éxito de ejecución del programa.

### Demostración nativa y prueba visual

Documentar en `DEMOSTRACION.md` los siguientes pasos con las rutas finales:

1. Abrir `PROCESADOR/PROCESSOR_v3.aws`, activar diseño `processor`, abrir `fuentes/ProcesadorSegmentado.bde`. Compilar fuentes en el orden registrado y compilar/regenerar desde el BDE, no solo la instantánea. Superior de circuito `ProcesadorSegmentado(Estructural)`; para estímulo reproducible seleccionar `BancoPruebasProcesador(pruebas)`, con reloj 20 ns y reset alto los primeros 40 ns.
2. Poner el directorio de trabajo de la consola de Active-HDL en la raíz física `PROCESADOR/procesador`; confirmar ese directorio antes de inicializar. Desde una terminal situada en esa misma raíz, ejecutar `python3 simulacion/seleccionar_programa.py simulacion/programas/Demo42.hex` (en Windows, `py -3` en lugar de `python3` si corresponde). La salida debe señalar `PROCESADOR/procesador/programa_seleccionado.txt`.
3. Elegir **Simulation → Initialize Simulation** y ejecutar 1 us. Observar la nota de archivo cargado, PC inicial 0 y la escritura en `uut.MemoriaDatos`: puerto `we`, `a=00000100`, `di=0000002A` en flanco ascendente. En **Design Browser → Structure**, abrir `uut → MemoriaDatos → ram` y desplegar índices decimales 256–259; mostrar esos elementos en hexadecimal o añadirlos a Waveform: `2A,00,00,00`. Mostrar además `dato_memoria_mem`/`dato_escritura_wb` del LW y x3=42. No decir que el array de bytes tiene una celda de 32 bits si el visor no la agrupa.
4. **Simulation → End Simulation**. Ejecutar el mismo selector con `simulacion/programas/Demo84.hex`; volver a **Initialize Simulation**, no recompilar ni regenerar. Ejecutar 1 us y mostrar `a=00000100`, `di=00000054`, RAM=`54,00,00,00` y x3=84. El archivo y su selección se leen durante esta nueva inicialización.
5. Para ROM originales: `python3 simulacion/seleccionar_programa.py --rom`; inicializar con `programa_sel=0` o 1, cambiar el selector durante reset y ejecutar 40 us. El cambio de ROM no borra el resto de RAM.

Si Active-HDL no es accesible, ejecutar GHDL y el contrato BDE/netlist, abrir la representación `simulacion/work/esquema.svg` para inspección visual y declarar pendiente **apertura, DRC, regeneración y compilación/simulación nativas**, incluidos los detalles del visor de arrays de la versión instalada. No presentar una imagen SVG como captura ni una compilación GHDL como evidencia nativa. La guía debe distinguir los pasos documentados de los efectivamente ejecutados.

Fuentes oficiales consultadas: [Aldec, compilación e inicialización de Active-HDL](https://www.aldec.com/en/support/resources/documentation/articles/1054), [actualización de símbolos](https://www.aldec.com/files/tutorials/BDE_Symbol.pdf) y [objetos/genéricos del BDE](https://support.aldec.com/files/file/Design%20Entry-BDE_bw.pdf). El primero confirma `$dsn\\compile` y los menús Initialize/End Simulation; ninguno prueba aquí una serialización manual nueva de genéricos.

## Archivos críticos y anclas

Las rutas de esta tabla son las **anteriores** al renombrado; releer sus versiones actuales antes de editar.

| Archivo | Ancla | Motivo no obvio |
|---|---|---|
| `PROCESADOR/processor/src/bancoderegistros.vhd` | proceso de escritura y asignaciones do1/do2, líneas 34–50 | x28/x29 prevalecen sobre escrituras; bypass no debe romperlo. |
| `PROCESADOR/processor/src/memoriaprograma.vhd` | `cargar`, `contenido`, líneas 48–137 | lector existente inicializa una constante; no se recarga con reset. |
| `PROCESADOR/processor/src/top.bde` | cabecera, SYMBOL, página funcional desde línea 2055 | formato real de pines/instancias/segmentos; rótulos no son conexiones. |
| `PROCESADOR/processor/sim/verificar.py` | `Architecture`, `check_trace`, `compile_fixture`, `check_readback`, `check_bde` | el oráculo temporal es monociclo; el parser BDE no compara actualmente la netlist. |
| `PROCESADOR/processor/processor.adf` | Files.Data y file_out, líneas 55–77 | migrar tanto fuentes como relación BDE→HDL generado. |

## Supuestos y contingencias

- El usuario eligió el **selector previo** para la exposición. El archivo de selección reside en el cwd de inicialización; ausencia/vacío conserva las dos ROM, una ruta selecciona exclusivamente programa externo. La guía hace explícita esta precedencia para evitar ejecutar por accidente un archivo seleccionado antes.
- No hay binario final del compilador. Las demos son código máquina compatible; la aceptación de un futuro programa exige que el compilador externo produzca únicamente la ISA enumerada y que su entrada esté en PC=0. Si contiene instrucciones ajenas o necesita runtime/datos no cargados, corregir ese programa o su compilación externa; no ampliar silenciosamente el procesador.
- Si Active-HDL pasa a estar disponible, regenerar y repetir las pruebas sobre su HDL; si no, entregar implementación portable y esquema conectado con la limitación nativa explícita autorizada por el usuario. Si la regeneración nativa cambia nombres jerárquicos, adaptar observaciones a puertos reales; no añadir aliases solo para los tests.
- Si las fuentes o rutas cambian durante la ejecución, conservar los cambios ajenos y trasladar estas modificaciones a sus equivalentes actuales; no restaurar versiones antiguas ni modificar `DOCUMENTATION/Otro equipo`.
