# Procesador segmentado: compilación y demostración

## Diseño y límites

Cinco etapas IF, ID, EX, MEM y WB, con cuatro registros entre etapas. `UnidadReenvio` prioriza EX/MEM sobre MEM/WB y alimenta ambos operandos, stores y comparaciones de ramas. `DeteccionRiesgos` detiene PC e IF/ID un ciclo cuando una carga precede inmediatamente a un consumidor real; ID/EX recibe una burbuja. Un salto tomado en EX descarta las dos instrucciones jóvenes. Reset reinicia PC y vacía el pipeline; no borra RAM ni los registros generales. x0 es cero; x28 y x29 conservan DEADBEEF y CAFEBABE.

La ALU, RAM, ROM, extensión de signo y construcción de inmediatos se reutilizan. Se adaptaron banco, control, PC y memoria de programa. Las tres entradas del circuito son `clk`, `reset`, `programa_sel`.

Los fallos de alineación/rango de búsqueda se transportan como dos bits por IF/ID e ID/EX y se diagnostican solo al alcanzar EX válida. Así una búsqueda especulativa descartada no aborta el programa: una rama terminal en la última palabra válida también funciona. Un acceso realmente ejecutado fuera de rango o no alineado sigue causando fallo explícito. No se incorporan instrucciones ni un manejador de excepciones nuevo.

**ISA admitida:** ADD/SUB/SLL/SLT/SLTU/XOR/SRL/SRA/OR/AND; ADDI/SLLI/SLTI/SLTIU/XORI/SRLI/SRAI/ORI/ANDI; LB/LH/LW/LBU/LHU; SB/SH/SW; BEQ/BNE/BLT/BGE/BLTU/BGEU. No hay LUI/AUIPC/JAL/JALR, multiplicación/división, instrucciones comprimidas, runtime ni llamadas al sistema. No usar x28/x29 como registros escribibles ni asumir un SP inicializado. Las codificaciones no admitidas avanzan sin efectos; no son una forma de ejecutar código generado incompatible.

## Compilación portable y pruebas

Desde `PROCESADOR/procesador`:

```sh
python3 simulacion/verificar.py
```

El runner utiliza GHDL de PATH, `GHDL` o la distribución local `.verification/usr/bin/ghdl-mcode`, siempre con `--std=93`. No requiere instalar dependencias. Analiza las fuentes en `compilation.order` y luego el VHDL estructural y los bancos. Comprueba las unidades existentes, forwarding, prioridades, WB→ID, load-use de una pausa, stores, ramas y descarte, registros protegidos, reset en vuelo, secuencias completas y readback físico de las 30/112 palabras, cargador y conversor, dos demos sin recompilar y el grafo BDE frente a la netlist.

Resultados nuevos en `simulacion/work/resultados.json`, comandos/diagnósticos en `comandos.log`, trazas VCD y representación del **BDE real** en `esquema.svg`. Los fallos intencionados de formato/alineación/rango se verifican como errores esperados, no se cuentan como programas ejecutados correctamente. Los resultados históricos anteriores no prueban esta implementación.

`simulacion/GenerarEsquema.py` describe el mismo circuito estructural en formato SCHM0102; su salida estándar permite reconstruir el BDE después de un cambio deliberado de interconexión. No es Bde2Vhdl y no valida el editor nativo.

## Una compilación en Active-HDL

1. Abrir `PROCESADOR/PROCESSOR_v3.aws` y activar el diseño/biblioteca lógica `processor`. Su ruta física ahora es `PROCESADOR/procesador`.
2. Abrir `fuentes/ProcesadorSegmentado.bde`. Se ven las etapas, los cuatro registros y las redes de reenvío, pausa y descarte. El formato es el de los diagramas existentes, con conexiones, buses y extracciones reales.
3. Compilar las fuentes en el orden de `compilation.order`. Compilar el **BDE** para que Active-HDL regenere `compile/ProcesadorSegmentado.vhd`; no limitarse a compilar la instantánea portable. Ejecutar DRC y resolver cualquier diagnóstico nativo antes de la exposición.
4. Compilar después `simulacion/BancoPruebasProcesador.vhd` (registrado en el proyecto, deshabilitado en la compilación del circuito). Seleccionar `BancoPruebasProcesador(pruebas)` como top de simulación. El circuito dentro de `uut` es `ProcesadorSegmentado(Estructural)`. El banco genera reloj de 20 ns y reset alto los primeros 40 ns; dejar `cambiar=false` y `reiniciar_en_vuelo=false`.
5. Fijar el directorio de trabajo de la consola de simulación a la raíz **física** de `PROCESADOR/procesador` y confirmarlo antes de inicializar. La selección de programa se busca únicamente en ese directorio. Si la instalación de Active-HDL no coincide con la ruta histórica de bibliotecas estándar en `PROCESADOR/library.cfg`, ajustar allí el `$include` a la instalación local, no las instrucciones del procesador.

## Demo 42: seleccionar y mostrar RAM[0x100]

En una terminal situada en `PROCESADOR/procesador`:

```sh
python3 simulacion/seleccionar_programa.py simulacion/programas/Demo42.hex
```

En Windows puede usarse `py -3` en lugar de `python3`. El comando imprime la ruta absoluta elegida y la ubicación de `programa_seleccionado.txt`. Ese pequeño archivo contiene una ruta, sin comillas; el diseño y el esquema no cambian. Si el simulador utiliza otro directorio de trabajo, indicarlo con `--directorio-simulacion "RUTA"` y confirmar que corresponde al directorio real desde el que se inicializa.

1. **Simulation → Initialize Simulation**. La consola debe informar `MemoriaPrograma: cargando <ruta>` y PC debe comenzar en 0.
2. Añadir a Waveform, desde **Design Browser → Structure → uut**, `pc_if`, `pc_ex`, `valida_id`, `valida_ex`, `valida_mem`, `valida_wb`, `pausa`, `salto_tomado`, `escribir_memoria`, `resultado_mem`, `dato_almacenar_mem`, `dato_memoria_mem` y `dato_escritura_wb`. Usar radix hexadecimal para buses.
3. Ejecutar **Run For: 1 us**. En el store, los puertos reales de `uut.MemoriaDatos` muestran `we=1`, `a=00000100`, `di=0000002A` antes del flanco ascendente. Con el banco suministrado, el primer flanco activo es 50 ns; ese store llega a MEM en C6 (150 ns).
4. Abrir **Structure → uut → MemoriaDatos → ram**, desplegar los índices **decimales** 256, 257, 258 y 259 y mostrarlos en hexadecimal o añadirlos a Waveform. Deben ser `2A`, `00`, `00`, `00`. RAM está organizada por **bytes**, little-endian: esos cuatro elementos representan `0x0000002A` en la dirección byte `0x100`, no cuatro palabras.
5. La instrucción LW incluida en el ejemplo vuelve a leer esa RAM física: `dato_memoria_mem=0000002A`, después `dato_escritura_wb=0000002A`, con destino x3. En `uut.BancoRegistros.registers(3)` debe verse `0000002A` si el visor permite desplegar ese array.
6. Tras tres NOP, el programa guarda x3 en `0x104`. Ese store usa una lectura del banco posterior a WB, fuera de las ventanas de forwarding y bypass; permite verificar que el valor se escribió realmente en x3 y no solo apareció en el bus WB. En Demo84 guarda de la misma forma 84.

## Demo 84: cambiar solo el archivo

1. **Simulation → End Simulation**; no recompilar ni regenerar.
2. En la misma terminal:

```sh
python3 simulacion/seleccionar_programa.py simulacion/programas/Demo84.hex
```

3. Volver a **Initialize Simulation**, ejecutar 1 us y mostrar las mismas señales y dirección. Ahora `di=00000054`; RAM[256..259] debe ser `54 00 00 00`; el LW y x3 deben devolver 84. Este programa construye 84 a partir de 21 mediante SLLI y ejercita reenvío hacia ALU y store.

Los archivos se leen una vez en cada inicialización. Aplicar solo reset no vuelve a leerlos. La nota de archivo cargado permite detectar una selección vieja o un directorio de trabajo equivocado.

## Fibonacci y Collatz

```sh
python3 simulacion/seleccionar_programa.py --rom
```

Inicializar de nuevo. Con selección vacía o ausente se conservan las ROM originales: `programa_sel=0` guarda F(0)..F(29), 30 palabras en direcciones 0..116, último 514229; `programa_sel=1` guarda los 112 valores de Collatz desde 27 hasta 1, en direcciones 0..444. Ejecutar 40 us. Cambiar `programa_sel` durante reset. RAM no se borra al cambiar; no confundir posiciones sobrantes de una ejecución anterior con resultados nuevos. El PC de búsqueda puede avanzar y redirigirse en el bucle terminal: observar la rama válida en EX, no exigir PC_IF constante.

## Programa del compilador externo

Enlazar el punto de entrada en dirección 0. Antes de convertir, revisar **todo el desensamblado**: `-march=rv32i` permite instrucciones que este procesador no implementa. Evitar prólogos/retornos, llamadas, direcciones globales construidas con LUI/AUIPC, bibliotecas y datos que exijan un cargador. La selección de archivo no añade soporte para esas instrucciones.

Si la herramienta entrega ELF, extraer únicamente el código compatible (sustituir el prefijo por el del toolchain instalado):

```sh
riscv32-unknown-elf-objdump -d programa.elf
riscv32-unknown-elf-objcopy -O binary -j .text programa.elf programa.bin
python3 simulacion/convertir_bin_a_hex.py programa.bin programa.hex
python3 simulacion/seleccionar_programa.py programa.hex
```

Si ya entrega `.bin`, comenzar en la tercera línea. El conversor interpreta cuatro bytes little-endian por instrucción: `93 00 00 10` se convierte en `10000093`, no en `93000010`. No extrae ni inicializa `.data` o `.bss`.

Formato: ocho dígitos hexadecimales por línea, sin `0x`, comentarios ni cabeceras; mayúsculas/minúsculas y líneas vacías admitidas, LF o CRLF. La primera palabra ocupa PC=0 y las siguientes 4,8,…; capacidad externa 1024 instrucciones y resto NOP. Un archivo seleccionado inexistente, vacío, mal formado o demasiado grande causa fallo explícito. Una selección externa prevalece sobre `programa_sel` hasta ejecutar `--rom` y volver a inicializar.

## Nombres migrados

| Anterior | Nuevo |
|---|---|
| `PROCESADOR/processor/` | `PROCESADOR/procesador/` |
| `src/` | `fuentes/` |
| `sim/` | `simulacion/` |
| `alu.vhd` | `ALU.vhd` |
| `bancoderegistros.vhd` | `BancoDeRegistros.vhd` |
| `concatenador.vhd` | `ConcatenadorInmediato.vhd` |
| `control.vhd` | `Control.vhd` |
| `generadorinmediato.vhd` | `GeneradorDesplazamientoSalto.vhd` |
| `logicasalto.vhd` | `ControlFlujo.vhd` |
| `memoriaprograma.vhd` | `MemoriaPrograma.vhd` |
| `memoriadatos.vhd` | `MemoriaDatos.vhd` |
| `moduloMemoriaFibonacci.vhd` | `MemoriaFibonacci.vhd` |
| `moduloMemoriaCollatz.vhd` | `MemoriaCollatz.vhd` |
| `mux32.vhd` | `Mux32.vhd` |
| `mux5.vhd` | `SelectorInmediato.vhd` |
| `muxsalto.vhd` | `SelectorIncrementoPC.vhd` |
| `sumadorpc.vhd` | `SumadorPC.vhd` |
| `contadorprograma.vhd` | `ContadorPrograma.vhd` |
| `signExtension.vhd` | `ExtensorSigno.vhd` |
| `src/top.bde` | `fuentes/ProcesadorSegmentado.bde` |
| `compile/top.vhd` | `compile/ProcesadorSegmentado.vhd` |
| `sim/tb_top.vhd` | `simulacion/BancoPruebasProcesador.vhd` |
| `sim/tb_unidades.vhd` | `simulacion/BancoPruebasUnidades.vhd` |

Se conservan `compile/`, biblioteca `processor`, `processor.adf` y `PROCESSOR_v3.aws` por su función nativa. Los `.LIB/.mgf`, logs y respaldos históricos no se parchean como si fueran fuentes; Active-HDL debe reconstruir sus índices tras compilar.

## Límite de evidencia nativa

El entorno de implementación no dispone de Active-HDL/Bde2Vhdl/Wine en PATH. GHDL y la comprobación de pines, anchos, taps, geometría, conectividad y mapas BDE/VHDL son pruebas portables, **no** apertura, DRC, regeneración ni simulación nativas. Estos últimos pasos y los detalles del visor de arrays de la versión instalada deben comprobarse en Active-HDL antes de la exposición. `esquema.svg` representa las conexiones del archivo BDE, no es una captura del editor nativo.
