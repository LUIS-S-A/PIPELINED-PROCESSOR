---------------------------------------------------------------------------------------------------
--
-- Title       : Procesador segmentado de cinco etapas
-- Design      : processor
-- Author      : 
-- Company     : 
--
---------------------------------------------------------------------------------------------------
--
-- File        : d:\UTM\GITHUB\PIPELINED-PROCESSOR\PROCESADOR\procesador\compile\ProcesadorSegmentado.vhd
-- Generated   : Mon Dec 14 08:01:59 2026
-- From        : d:\UTM\GITHUB\PIPELINED-PROCESSOR\PROCESADOR\procesador\src\ProcesadorSegmentado.bde
-- By          : Bde2Vhdl ver. 2.6
--
---------------------------------------------------------------------------------------------------
--
-- Description : 
--
---------------------------------------------------------------------------------------------------
-- Design unit header --
library IEEE;
use IEEE.std_logic_1164.all;


entity ProcesadorSegmentado is
  port(
       clk : in STD_LOGIC;
       programa_sel : in STD_LOGIC;
       reset : in STD_LOGIC
  );
end ProcesadorSegmentado;

architecture Estructural of ProcesadorSegmentado is

---- Component declarations -----

component ALU
  port (
       operacion : in STD_LOGIC_VECTOR(3 downto 0);
       operando_a : in STD_LOGIC_VECTOR(31 downto 0);
       operando_b : in STD_LOGIC_VECTOR(31 downto 0);
       resultado : out STD_LOGIC_VECTOR(31 downto 0)
  );
end component;
component BancoDeRegistros
  port (
       a1 : in STD_LOGIC_VECTOR(4 downto 0);
       a2 : in STD_LOGIC_VECTOR(4 downto 0);
       ad : in STD_LOGIC_VECTOR(4 downto 0);
       clk : in STD_LOGIC;
       di : in STD_LOGIC_VECTOR(31 downto 0);
       we : in STD_LOGIC;
       do1 : out STD_LOGIC_VECTOR(31 downto 0);
       do2 : out STD_LOGIC_VECTOR(31 downto 0)
  );
end component;
component ConcatenadorInmediato
  port (
       bits_altos : in STD_LOGIC_VECTOR(6 downto 0);
       bits_bajos : in STD_LOGIC_VECTOR(4 downto 0);
       salida : out STD_LOGIC_VECTOR(11 downto 0)
  );
end component;
component ContadorPrograma
  port (
       clk : in STD_LOGIC;
       habilitar : in STD_LOGIC;
       pc_siguiente : in STD_LOGIC_VECTOR(31 downto 0);
       reset : in STD_LOGIC;
       pc_actual : out STD_LOGIC_VECTOR(31 downto 0)
  );
end component;
component Control
  port (
       funct3 : in STD_LOGIC_VECTOR(2 downto 0);
       funct7 : in STD_LOGIC_VECTOR(6 downto 0);
       opcode : in STD_LOGIC_VECTOR(6 downto 0);
       reset : in STD_LOGIC;
       alu2reg : out STD_LOGIC;
       alu_src : out STD_LOGIC;
       br_neg : out STD_LOGIC;
       branch : out STD_LOGIC;
       imm_rd : out STD_LOGIC;
       mem_rd : out STD_LOGIC;
       operacion : out STD_LOGIC_VECTOR(3 downto 0);
       usa_rs1 : out STD_LOGIC;
       usa_rs2 : out STD_LOGIC;
       we : out STD_LOGIC;
       wem : out STD_LOGIC
  );
end component;
component ControlFlujo
  port (
       br_neg_ex : in STD_LOGIC;
       branch_ex : in STD_LOGIC;
       comparacion_ex : in STD_LOGIC;
       desplazamiento_ex : in STD_LOGIC_VECTOR(31 downto 0);
       fallo_ex : in STD_LOGIC_VECTOR(1 downto 0);
       mem_rd_mem : in STD_LOGIC;
       pausa : in STD_LOGIC;
       pc_ex : in STD_LOGIC_VECTOR(31 downto 0);
       pc_if : in STD_LOGIC_VECTOR(31 downto 0);
       reset : in STD_LOGIC;
       valida_ex : in STD_LOGIC;
       valida_mem : in STD_LOGIC;
       valida_wb : in STD_LOGIC;
       we_wb : in STD_LOGIC;
       wem_mem : in STD_LOGIC;
       burbuja_ex : out STD_LOGIC;
       descartar : out STD_LOGIC;
       escribir_memoria : out STD_LOGIC;
       escribir_registro : out STD_LOGIC;
       habilitar_pc : out STD_LOGIC;
       leer_memoria : out STD_LOGIC;
       pc_siguiente : out STD_LOGIC_VECTOR(31 downto 0);
       salto_tomado : out STD_LOGIC
  );
end component;
component DeteccionRiesgos
  port (
       mem_rd_ex : in STD_LOGIC;
       rd_ex : in STD_LOGIC_VECTOR(4 downto 0);
       rs1_id : in STD_LOGIC_VECTOR(4 downto 0);
       rs2_id : in STD_LOGIC_VECTOR(4 downto 0);
       usa_rs1_id : in STD_LOGIC;
       usa_rs2_id : in STD_LOGIC;
       valida_ex : in STD_LOGIC;
       valida_id : in STD_LOGIC;
       we_ex : in STD_LOGIC;
       pausa : out STD_LOGIC
  );
end component;
component ExtensorSigno
  port (
       entrada : in STD_LOGIC_VECTOR(11 downto 0);
       salida : out STD_LOGIC_VECTOR(31 downto 0)
  );
end component;
component GeneradorDesplazamientoSalto
  port (
       instruccion : in STD_LOGIC_VECTOR(31 downto 0);
       desplazamiento : out STD_LOGIC_VECTOR(31 downto 0)
  );
end component;
component MemoriaDatos
  port (
       a : in STD_LOGIC_VECTOR(31 downto 0);
       clk : in STD_LOGIC;
       di : in STD_LOGIC_VECTOR(31 downto 0);
       funct3 : in STD_LOGIC_VECTOR(2 downto 0);
       re : in STD_LOGIC;
       we : in STD_LOGIC;
       dato : out STD_LOGIC_VECTOR(31 downto 0)
  );
end component;
component MemoriaPrograma
  port (
       a : in STD_LOGIC_VECTOR(31 downto 0);
       programa_sel : in STD_LOGIC;
       fallo_busqueda : out STD_LOGIC_VECTOR(1 downto 0);
       instruccion : out STD_LOGIC_VECTOR(31 downto 0)
  );
end component;
component Mux32
  port (
       d0 : in STD_LOGIC_VECTOR(31 downto 0);
       d1 : in STD_LOGIC_VECTOR(31 downto 0);
       sel : in STD_LOGIC;
       y : out STD_LOGIC_VECTOR(31 downto 0)
  );
end component;
component RegistroEXMEM
  port (
       alu2reg_entrada : in STD_LOGIC;
       clk : in STD_LOGIC;
       dato_almacenar_entrada : in STD_LOGIC_VECTOR(31 downto 0);
       funct3_entrada : in STD_LOGIC_VECTOR(2 downto 0);
       mem_rd_entrada : in STD_LOGIC;
       rd_entrada : in STD_LOGIC_VECTOR(4 downto 0);
       reset : in STD_LOGIC;
       resultado_entrada : in STD_LOGIC_VECTOR(31 downto 0);
       valida_entrada : in STD_LOGIC;
       we_entrada : in STD_LOGIC;
       wem_entrada : in STD_LOGIC;
       alu2reg_salida : out STD_LOGIC;
       dato_almacenar_salida : out STD_LOGIC_VECTOR(31 downto 0);
       funct3_salida : out STD_LOGIC_VECTOR(2 downto 0);
       mem_rd_salida : out STD_LOGIC;
       rd_salida : out STD_LOGIC_VECTOR(4 downto 0);
       resultado_salida : out STD_LOGIC_VECTOR(31 downto 0);
       valida_salida : out STD_LOGIC;
       we_salida : out STD_LOGIC;
       wem_salida : out STD_LOGIC
  );
end component;
component RegistroIDEX
  port (
       alu2reg_entrada : in STD_LOGIC;
       alu_src_entrada : in STD_LOGIC;
       br_neg_entrada : in STD_LOGIC;
       branch_entrada : in STD_LOGIC;
       burbuja : in STD_LOGIC;
       clk : in STD_LOGIC;
       desplazamiento_entrada : in STD_LOGIC_VECTOR(31 downto 0);
       fallo_entrada : in STD_LOGIC_VECTOR(1 downto 0);
       funct3_entrada : in STD_LOGIC_VECTOR(2 downto 0);
       inmediato_entrada : in STD_LOGIC_VECTOR(31 downto 0);
       mem_rd_entrada : in STD_LOGIC;
       op1_entrada : in STD_LOGIC_VECTOR(31 downto 0);
       op2_entrada : in STD_LOGIC_VECTOR(31 downto 0);
       operacion_entrada : in STD_LOGIC_VECTOR(3 downto 0);
       pc_entrada : in STD_LOGIC_VECTOR(31 downto 0);
       rd_entrada : in STD_LOGIC_VECTOR(4 downto 0);
       reset : in STD_LOGIC;
       rs1_entrada : in STD_LOGIC_VECTOR(4 downto 0);
       rs2_entrada : in STD_LOGIC_VECTOR(4 downto 0);
       valida_entrada : in STD_LOGIC;
       we_entrada : in STD_LOGIC;
       wem_entrada : in STD_LOGIC;
       alu2reg_salida : out STD_LOGIC;
       alu_src_salida : out STD_LOGIC;
       br_neg_salida : out STD_LOGIC;
       branch_salida : out STD_LOGIC;
       desplazamiento_salida : out STD_LOGIC_VECTOR(31 downto 0);
       fallo_salida : out STD_LOGIC_VECTOR(1 downto 0);
       funct3_salida : out STD_LOGIC_VECTOR(2 downto 0);
       inmediato_salida : out STD_LOGIC_VECTOR(31 downto 0);
       mem_rd_salida : out STD_LOGIC;
       op1_salida : out STD_LOGIC_VECTOR(31 downto 0);
       op2_salida : out STD_LOGIC_VECTOR(31 downto 0);
       operacion_salida : out STD_LOGIC_VECTOR(3 downto 0);
       pc_salida : out STD_LOGIC_VECTOR(31 downto 0);
       rd_salida : out STD_LOGIC_VECTOR(4 downto 0);
       rs1_salida : out STD_LOGIC_VECTOR(4 downto 0);
       rs2_salida : out STD_LOGIC_VECTOR(4 downto 0);
       valida_salida : out STD_LOGIC;
       we_salida : out STD_LOGIC;
       wem_salida : out STD_LOGIC
  );
end component;
component RegistroIFID
  port (
       clk : in STD_LOGIC;
       descartar : in STD_LOGIC;
       fallo_entrada : in STD_LOGIC_VECTOR(1 downto 0);
       habilitar : in STD_LOGIC;
       instruccion_entrada : in STD_LOGIC_VECTOR(31 downto 0);
       pc_entrada : in STD_LOGIC_VECTOR(31 downto 0);
       reset : in STD_LOGIC;
       fallo_salida : out STD_LOGIC_VECTOR(1 downto 0);
       instruccion_salida : out STD_LOGIC_VECTOR(31 downto 0);
       pc_salida : out STD_LOGIC_VECTOR(31 downto 0);
       valida_salida : out STD_LOGIC
  );
end component;
component RegistroMEMWB
  port (
       alu2reg_entrada : in STD_LOGIC;
       clk : in STD_LOGIC;
       dato_memoria_entrada : in STD_LOGIC_VECTOR(31 downto 0);
       rd_entrada : in STD_LOGIC_VECTOR(4 downto 0);
       reset : in STD_LOGIC;
       resultado_entrada : in STD_LOGIC_VECTOR(31 downto 0);
       valida_entrada : in STD_LOGIC;
       we_entrada : in STD_LOGIC;
       alu2reg_salida : out STD_LOGIC;
       dato_memoria_salida : out STD_LOGIC_VECTOR(31 downto 0);
       rd_salida : out STD_LOGIC_VECTOR(4 downto 0);
       resultado_salida : out STD_LOGIC_VECTOR(31 downto 0);
       valida_salida : out STD_LOGIC;
       we_salida : out STD_LOGIC
  );
end component;
component SelectorInmediato
  port (
       d0 : in STD_LOGIC_VECTOR(4 downto 0);
       d1 : in STD_LOGIC_VECTOR(4 downto 0);
       sel : in STD_LOGIC;
       y : out STD_LOGIC_VECTOR(4 downto 0)
  );
end component;
component UnidadReenvio
  port (
       dato_escritura_wb : in STD_LOGIC_VECTOR(31 downto 0);
       mem_rd_mem : in STD_LOGIC;
       op1_ex : in STD_LOGIC_VECTOR(31 downto 0);
       op2_ex : in STD_LOGIC_VECTOR(31 downto 0);
       rd_mem : in STD_LOGIC_VECTOR(4 downto 0);
       rd_wb : in STD_LOGIC_VECTOR(4 downto 0);
       resultado_mem : in STD_LOGIC_VECTOR(31 downto 0);
       rs1_ex : in STD_LOGIC_VECTOR(4 downto 0);
       rs2_ex : in STD_LOGIC_VECTOR(4 downto 0);
       valida_mem : in STD_LOGIC;
       valida_wb : in STD_LOGIC;
       we_mem : in STD_LOGIC;
       we_wb : in STD_LOGIC;
       op1_reenviado : out STD_LOGIC_VECTOR(31 downto 0);
       op2_reenviado : out STD_LOGIC_VECTOR(31 downto 0)
  );
end component;

---- Signal declarations used on the diagram ----

signal alu2reg_ex : STD_LOGIC;
signal alu2reg_id : STD_LOGIC;
signal alu2reg_mem : STD_LOGIC;
signal alu2reg_wb : STD_LOGIC;
signal alu_src_ex : STD_LOGIC;
signal alu_src_id : STD_LOGIC;
signal branch_ex : STD_LOGIC;
signal branch_id : STD_LOGIC;
signal br_neg_ex : STD_LOGIC;
signal br_neg_id : STD_LOGIC;
signal burbuja_ex : STD_LOGIC;
signal descartar : STD_LOGIC;
signal escribir_memoria : STD_LOGIC;
signal escribir_registro : STD_LOGIC;
signal habilitar_pc : STD_LOGIC;
signal imm_rd_id : STD_LOGIC;
signal leer_memoria : STD_LOGIC;
signal mem_rd_ex : STD_LOGIC;
signal mem_rd_id : STD_LOGIC;
signal mem_rd_mem : STD_LOGIC;
signal pausa : STD_LOGIC;
signal salto_tomado : STD_LOGIC;
signal usa_rs1_id : STD_LOGIC;
signal usa_rs2_id : STD_LOGIC;
signal valida_ex : STD_LOGIC;
signal valida_id : STD_LOGIC;
signal valida_mem : STD_LOGIC;
signal valida_wb : STD_LOGIC;
signal wem_ex : STD_LOGIC;
signal wem_id : STD_LOGIC;
signal wem_mem : STD_LOGIC;
signal we_ex : STD_LOGIC;
signal we_id : STD_LOGIC;
signal we_mem : STD_LOGIC;
signal we_wb : STD_LOGIC;
signal dato_almacenar_mem : STD_LOGIC_VECTOR (31 downto 0);
signal dato_escritura_wb : STD_LOGIC_VECTOR (31 downto 0);
signal dato_memoria_mem : STD_LOGIC_VECTOR (31 downto 0);
signal dato_memoria_wb : STD_LOGIC_VECTOR (31 downto 0);
signal desplazamiento_ex : STD_LOGIC_VECTOR (31 downto 0);
signal desplazamiento_id : STD_LOGIC_VECTOR (31 downto 0);
signal fallo_ex : STD_LOGIC_VECTOR (1 downto 0);
signal fallo_id : STD_LOGIC_VECTOR (1 downto 0);
signal fallo_if : STD_LOGIC_VECTOR (1 downto 0);
signal funct3_ex : STD_LOGIC_VECTOR (2 downto 0);
signal funct3_mem : STD_LOGIC_VECTOR (2 downto 0);
signal inmediato_12_id : STD_LOGIC_VECTOR (11 downto 0);
signal inmediato_bajo_id : STD_LOGIC_VECTOR (4 downto 0);
signal inmediato_ex : STD_LOGIC_VECTOR (31 downto 0);
signal inmediato_id : STD_LOGIC_VECTOR (31 downto 0);
signal instruccion_id : STD_LOGIC_VECTOR (31 downto 0);
signal instruccion_if : STD_LOGIC_VECTOR (31 downto 0);
signal op1_ex : STD_LOGIC_VECTOR (31 downto 0);
signal op1_id : STD_LOGIC_VECTOR (31 downto 0);
signal op1_reenviado : STD_LOGIC_VECTOR (31 downto 0);
signal op2_ex : STD_LOGIC_VECTOR (31 downto 0);
signal op2_id : STD_LOGIC_VECTOR (31 downto 0);
signal op2_reenviado : STD_LOGIC_VECTOR (31 downto 0);
signal operacion_ex : STD_LOGIC_VECTOR (3 downto 0);
signal operacion_id : STD_LOGIC_VECTOR (3 downto 0);
signal operando_b_ex : STD_LOGIC_VECTOR (31 downto 0);
signal pc_ex : STD_LOGIC_VECTOR (31 downto 0);
signal pc_id : STD_LOGIC_VECTOR (31 downto 0);
signal pc_if : STD_LOGIC_VECTOR (31 downto 0);
signal pc_siguiente : STD_LOGIC_VECTOR (31 downto 0);
signal rd_ex : STD_LOGIC_VECTOR (4 downto 0);
signal rd_mem : STD_LOGIC_VECTOR (4 downto 0);
signal rd_wb : STD_LOGIC_VECTOR (4 downto 0);
signal resultado_ex : STD_LOGIC_VECTOR (31 downto 0);
signal resultado_mem : STD_LOGIC_VECTOR (31 downto 0);
signal resultado_wb : STD_LOGIC_VECTOR (31 downto 0);
signal rs1_ex : STD_LOGIC_VECTOR (4 downto 0);
signal rs2_ex : STD_LOGIC_VECTOR (4 downto 0);

begin

----  Component instantiations  ----

BancoRegistros : BancoDeRegistros
  port map(
       a1(0) => instruccion_id(15),
       a1(1) => instruccion_id(16),
       a1(2) => instruccion_id(17),
       a1(3) => instruccion_id(18),
       a1(4) => instruccion_id(19),
       a2(0) => instruccion_id(20),
       a2(1) => instruccion_id(21),
       a2(2) => instruccion_id(22),
       a2(3) => instruccion_id(23),
       a2(4) => instruccion_id(24),
       ad => rd_wb,
       clk => clk,
       di => dato_escritura_wb,
       do1 => op1_id,
       do2 => op2_id,
       we => escribir_registro
  );

ContadorPC : ContadorPrograma
  port map(
       clk => clk,
       habilitar => habilitar_pc,
       pc_actual => pc_if,
       pc_siguiente => pc_siguiente,
       reset => reset
  );

Decodificacion : Control
  port map(
       funct3(0) => instruccion_id(12),
       funct3(1) => instruccion_id(13),
       funct3(2) => instruccion_id(14),
       funct7(0) => instruccion_id(25),
       funct7(1) => instruccion_id(26),
       funct7(2) => instruccion_id(27),
       funct7(3) => instruccion_id(28),
       funct7(4) => instruccion_id(29),
       funct7(5) => instruccion_id(30),
       funct7(6) => instruccion_id(31),
       opcode(0) => instruccion_id(0),
       opcode(1) => instruccion_id(1),
       opcode(2) => instruccion_id(2),
       opcode(3) => instruccion_id(3),
       opcode(4) => instruccion_id(4),
       opcode(5) => instruccion_id(5),
       opcode(6) => instruccion_id(6),
       alu2reg => alu2reg_id,
       alu_src => alu_src_id,
       br_neg => br_neg_id,
       branch => branch_id,
       imm_rd => imm_rd_id,
       mem_rd => mem_rd_id,
       operacion => operacion_id,
       reset => reset,
       usa_rs1 => usa_rs1_id,
       usa_rs2 => usa_rs2_id,
       we => we_id,
       wem => wem_id
  );

Flujo : ControlFlujo
  port map(
       br_neg_ex => br_neg_ex,
       branch_ex => branch_ex,
       burbuja_ex => burbuja_ex,
       comparacion_ex => resultado_ex(0),
       descartar => descartar,
       desplazamiento_ex => desplazamiento_ex,
       escribir_memoria => escribir_memoria,
       escribir_registro => escribir_registro,
       fallo_ex => fallo_ex,
       habilitar_pc => habilitar_pc,
       leer_memoria => leer_memoria,
       mem_rd_mem => mem_rd_mem,
       pausa => pausa,
       pc_ex => pc_ex,
       pc_if => pc_if,
       pc_siguiente => pc_siguiente,
       reset => reset,
       salto_tomado => salto_tomado,
       valida_ex => valida_ex,
       valida_mem => valida_mem,
       valida_wb => valida_wb,
       we_wb => we_wb,
       wem_mem => wem_mem
  );

MemoriaInstrucciones : MemoriaPrograma
  port map(
       a => pc_if,
       fallo_busqueda => fallo_if,
       instruccion => instruccion_if,
       programa_sel => programa_sel
  );

Reenvio : UnidadReenvio
  port map(
       dato_escritura_wb => dato_escritura_wb,
       mem_rd_mem => mem_rd_mem,
       op1_ex => op1_ex,
       op1_reenviado => op1_reenviado,
       op2_ex => op2_ex,
       op2_reenviado => op2_reenviado,
       rd_mem => rd_mem,
       rd_wb => rd_wb,
       resultado_mem => resultado_mem,
       rs1_ex => rs1_ex,
       rs2_ex => rs2_ex,
       valida_mem => valida_mem,
       valida_wb => valida_wb,
       we_mem => we_mem,
       we_wb => we_wb
  );

Riesgos : DeteccionRiesgos
  port map(
       rs1_id(0) => instruccion_id(15),
       rs1_id(1) => instruccion_id(16),
       rs1_id(2) => instruccion_id(17),
       rs1_id(3) => instruccion_id(18),
       rs1_id(4) => instruccion_id(19),
       rs2_id(0) => instruccion_id(20),
       rs2_id(1) => instruccion_id(21),
       rs2_id(2) => instruccion_id(22),
       rs2_id(3) => instruccion_id(23),
       rs2_id(4) => instruccion_id(24),
       mem_rd_ex => mem_rd_ex,
       pausa => pausa,
       rd_ex => rd_ex,
       usa_rs1_id => usa_rs1_id,
       usa_rs2_id => usa_rs2_id,
       valida_ex => valida_ex,
       valida_id => valida_id,
       we_ex => we_ex
  );

SelectorEscrituraWB : Mux32
  port map(
       d0 => dato_memoria_wb,
       d1 => resultado_wb,
       sel => alu2reg_wb,
       y => dato_escritura_wb
  );

SelectorOperandoALU : Mux32
  port map(
       d0 => inmediato_ex,
       d1 => op2_reenviado,
       sel => alu_src_ex,
       y => operando_b_ex
  );

U_ConcatenadorInmediato : ConcatenadorInmediato
  port map(
       bits_altos(0) => instruccion_id(25),
       bits_altos(1) => instruccion_id(26),
       bits_altos(2) => instruccion_id(27),
       bits_altos(3) => instruccion_id(28),
       bits_altos(4) => instruccion_id(29),
       bits_altos(5) => instruccion_id(30),
       bits_altos(6) => instruccion_id(31),
       bits_bajos => inmediato_bajo_id,
       salida => inmediato_12_id
  );

U_ExtensorSigno : ExtensorSigno
  port map(
       entrada => inmediato_12_id,
       salida => inmediato_id
  );

U_GeneradorDesplazamientoSalto : GeneradorDesplazamientoSalto
  port map(
       desplazamiento => desplazamiento_id,
       instruccion => instruccion_id
  );

U_MemoriaDatos : MemoriaDatos
  port map(
       a => resultado_mem,
       clk => clk,
       dato => dato_memoria_mem,
       di => dato_almacenar_mem,
       funct3 => funct3_mem,
       re => leer_memoria,
       we => escribir_memoria
  );

U_RegistroEXMEM : RegistroEXMEM
  port map(
       alu2reg_entrada => alu2reg_ex,
       alu2reg_salida => alu2reg_mem,
       clk => clk,
       dato_almacenar_entrada => op2_reenviado,
       dato_almacenar_salida => dato_almacenar_mem,
       funct3_entrada => funct3_ex,
       funct3_salida => funct3_mem,
       mem_rd_entrada => mem_rd_ex,
       mem_rd_salida => mem_rd_mem,
       rd_entrada => rd_ex,
       rd_salida => rd_mem,
       reset => reset,
       resultado_entrada => resultado_ex,
       resultado_salida => resultado_mem,
       valida_entrada => valida_ex,
       valida_salida => valida_mem,
       we_entrada => we_ex,
       we_salida => we_mem,
       wem_entrada => wem_ex,
       wem_salida => wem_mem
  );

U_RegistroIDEX : RegistroIDEX
  port map(
       funct3_entrada(0) => instruccion_id(12),
       funct3_entrada(1) => instruccion_id(13),
       funct3_entrada(2) => instruccion_id(14),
       rd_entrada(0) => instruccion_id(7),
       rd_entrada(1) => instruccion_id(8),
       rd_entrada(2) => instruccion_id(9),
       rd_entrada(3) => instruccion_id(10),
       rd_entrada(4) => instruccion_id(11),
       rs1_entrada(0) => instruccion_id(15),
       rs1_entrada(1) => instruccion_id(16),
       rs1_entrada(2) => instruccion_id(17),
       rs1_entrada(3) => instruccion_id(18),
       rs1_entrada(4) => instruccion_id(19),
       rs2_entrada(0) => instruccion_id(20),
       rs2_entrada(1) => instruccion_id(21),
       rs2_entrada(2) => instruccion_id(22),
       rs2_entrada(3) => instruccion_id(23),
       rs2_entrada(4) => instruccion_id(24),
       alu2reg_entrada => alu2reg_id,
       alu2reg_salida => alu2reg_ex,
       alu_src_entrada => alu_src_id,
       alu_src_salida => alu_src_ex,
       br_neg_entrada => br_neg_id,
       br_neg_salida => br_neg_ex,
       branch_entrada => branch_id,
       branch_salida => branch_ex,
       burbuja => burbuja_ex,
       clk => clk,
       desplazamiento_entrada => desplazamiento_id,
       desplazamiento_salida => desplazamiento_ex,
       fallo_entrada => fallo_id,
       fallo_salida => fallo_ex,
       funct3_salida => funct3_ex,
       inmediato_entrada => inmediato_id,
       inmediato_salida => inmediato_ex,
       mem_rd_entrada => mem_rd_id,
       mem_rd_salida => mem_rd_ex,
       op1_entrada => op1_id,
       op1_salida => op1_ex,
       op2_entrada => op2_id,
       op2_salida => op2_ex,
       operacion_entrada => operacion_id,
       operacion_salida => operacion_ex,
       pc_entrada => pc_id,
       pc_salida => pc_ex,
       rd_salida => rd_ex,
       reset => reset,
       rs1_salida => rs1_ex,
       rs2_salida => rs2_ex,
       valida_entrada => valida_id,
       valida_salida => valida_ex,
       we_entrada => we_id,
       we_salida => we_ex,
       wem_entrada => wem_id,
       wem_salida => wem_ex
  );

U_RegistroIFID : RegistroIFID
  port map(
       clk => clk,
       descartar => descartar,
       fallo_entrada => fallo_if,
       fallo_salida => fallo_id,
       habilitar => habilitar_pc,
       instruccion_entrada => instruccion_if,
       instruccion_salida => instruccion_id,
       pc_entrada => pc_if,
       pc_salida => pc_id,
       reset => reset,
       valida_salida => valida_id
  );

U_RegistroMEMWB : RegistroMEMWB
  port map(
       alu2reg_entrada => alu2reg_mem,
       alu2reg_salida => alu2reg_wb,
       clk => clk,
       dato_memoria_entrada => dato_memoria_mem,
       dato_memoria_salida => dato_memoria_wb,
       rd_entrada => rd_mem,
       rd_salida => rd_wb,
       reset => reset,
       resultado_entrada => resultado_mem,
       resultado_salida => resultado_wb,
       valida_entrada => valida_mem,
       valida_salida => valida_wb,
       we_entrada => we_mem,
       we_salida => we_wb
  );

U_SelectorInmediato : SelectorInmediato
  port map(
       d0(0) => instruccion_id(20),
       d0(1) => instruccion_id(21),
       d0(2) => instruccion_id(22),
       d0(3) => instruccion_id(23),
       d0(4) => instruccion_id(24),
       d1(0) => instruccion_id(7),
       d1(1) => instruccion_id(8),
       d1(2) => instruccion_id(9),
       d1(3) => instruccion_id(10),
       d1(4) => instruccion_id(11),
       sel => imm_rd_id,
       y => inmediato_bajo_id
  );

UnidadALU : ALU
  port map(
       operacion => operacion_ex,
       operando_a => op1_reenviado,
       operando_b => operando_b_ex,
       resultado => resultado_ex
  );


end Estructural;
