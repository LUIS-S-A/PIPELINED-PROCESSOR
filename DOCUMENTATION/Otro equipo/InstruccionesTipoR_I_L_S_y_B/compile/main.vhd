---------------------------------------------------------------------------------------------------
--
-- Title       : No Title
-- Design      : InstruccionesTipoR_I_L_S_y_B
-- Author      : Raziel Morales
-- Company     : Raziel Morales
--
---------------------------------------------------------------------------------------------------
--
-- File        : c:\My_Designs\ProcesadorDeUnCicloConSaltos\InstruccionesTipoR_I_L_S_y_B\compile\main.vhd
-- Generated   : Sun Oct 25 15:09:33 2026
-- From        : c:\My_Designs\ProcesadorDeUnCicloConSaltos\InstruccionesTipoR_I_L_S_y_B\src\main.bde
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


entity main is
  port(
       CLK : in STD_LOGIC;
       RESET_PC : in STD_LOGIC
  );
end main;

architecture main of main is

---- Component declarations -----

component ALU
  port (
       ALU_OP : in STD_LOGIC_VECTOR(3 downto 0);
       OP1 : in STD_LOGIC_VECTOR(31 downto 0);
       OP2 : in STD_LOGIC_VECTOR(31 downto 0);
       RESULTADO : out STD_LOGIC_VECTOR(31 downto 0)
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
       inferiores : in STD_LOGIC_VECTOR(4 downto 0);
       superiores : in STD_LOGIC_VECTOR(6 downto 0);
       inmediato : out STD_LOGIC_VECTOR(11 downto 0)
  );
end component;
component ContadorPrograma
  port (
       clk : in STD_LOGIC;
       pc_siguiente : in STD_LOGIC_VECTOR(12 downto 0);
       reset : in STD_LOGIC;
       pc_actual : out STD_LOGIC_VECTOR(12 downto 0)
  );
end component;
component ControladorTipoR
  port (
       funct3 : in STD_LOGIC_VECTOR(2 downto 0);
       funct7 : in STD_LOGIC_VECTOR(6 downto 0);
       opcode : in STD_LOGIC_VECTOR(6 downto 0);
       alu_src : out STD_LOGIC;
       br_neg : out STD_LOGIC;
       branch : out STD_LOGIC;
       mem_read : out STD_LOGIC;
       mem_to_reg : out STD_LOGIC;
       mem_write : out STD_LOGIC;
       operacion : out STD_LOGIC_VECTOR(3 downto 0);
       we : out STD_LOGIC
  );
end component;
component ExtensorSigno
  port (
       inmediato : in STD_LOGIC_VECTOR(11 downto 0);
       salida : out STD_LOGIC_VECTOR(31 downto 0)
  );
end component;
component MemCollatz
  port (
       direccion : in STD_LOGIC_VECTOR(12 downto 0);
       instruccion : out STD_LOGIC_VECTOR(31 downto 0)
  );
end component;
component MemFibonacci30
  port (
       direccion : in STD_LOGIC_VECTOR(12 downto 0);
       instruccion : out STD_LOGIC_VECTOR(31 downto 0)
  );
end component;
component MemoriaDatos
  port (
       clk : in STD_LOGIC;
       di : in STD_LOGIC_VECTOR(31 downto 0);
       direccion : in STD_LOGIC_VECTOR(31 downto 0);
       mem_read : in STD_LOGIC;
       mem_write : in STD_LOGIC;
       do : out STD_LOGIC_VECTOR(31 downto 0)
  );
end component;
component MemoriaPrograma
  port (
       direccion : in STD_LOGIC_VECTOR(12 downto 0);
       instruccion : out STD_LOGIC_VECTOR(31 downto 0)
  );
end component;
component MUX2a1
  port (
       alu_src : in STD_LOGIC;
       entrada_I : in STD_LOGIC_VECTOR(31 downto 0);
       entrada_R : in STD_LOGIC_VECTOR(31 downto 0);
       salida : out STD_LOGIC_VECTOR(31 downto 0)
  );
end component;
component MUXInmediato5
  port (
       entrada_I : in STD_LOGIC_VECTOR(4 downto 0);
       entrada_S : in STD_LOGIC_VECTOR(4 downto 0);
       mem_write : in STD_LOGIC;
       salida : out STD_LOGIC_VECTOR(4 downto 0)
  );
end component;
component MUXMemoria
  port (
       entrada_ALU : in STD_LOGIC_VECTOR(31 downto 0);
       entrada_MEM : in STD_LOGIC_VECTOR(31 downto 0);
       mem_to_reg : in STD_LOGIC;
       salida : out STD_LOGIC_VECTOR(31 downto 0)
  );
end component;
component MUXSalto
  port (
       desplazamiento : in STD_LOGIC_VECTOR(12 downto 0);
       salto : in STD_LOGIC;
       salida : out STD_LOGIC_VECTOR(12 downto 0)
  );
end component;
component Ordenar_ExtSigno
  port (
       inferiores : in STD_LOGIC_VECTOR(4 downto 0);
       superiores : in STD_LOGIC_VECTOR(6 downto 0);
       inmediato : out STD_LOGIC_VECTOR(12 downto 0)
  );
end component;
component SumadorPC
  port (
       incremento : in STD_LOGIC_VECTOR(12 downto 0);
       pc_actual : in STD_LOGIC_VECTOR(12 downto 0);
       pc_siguiente : out STD_LOGIC_VECTOR(12 downto 0)
  );
end component;

----     Constants     -----
constant DANGLING_INPUT_CONSTANT : STD_LOGIC := 'Z';

---- Signal declarations used on the diagram ----

signal alu_src : STD_LOGIC;
signal branch : STD_LOGIC;
signal br_neg : STD_LOGIC;
signal mem_read : STD_LOGIC;
signal mem_to_reg : STD_LOGIC;
signal mem_write : STD_LOGIC;
signal NET2416 : STD_LOGIC;
signal NET2928 : STD_LOGIC;
signal NET3043 : STD_LOGIC;
signal Salto : STD_LOGIC;
signal DATO_IN : STD_LOGIC_VECTOR (31 downto 0);
signal DATO_MEM : STD_LOGIC_VECTOR (31 downto 0);
signal Imm : STD_LOGIC_VECTOR (11 downto 0);
signal INCREMENTO : STD_LOGIC_VECTOR (31 downto 0);
signal INM : STD_LOGIC_VECTOR (4 downto 0);
signal INMEDIATO : STD_LOGIC_VECTOR (31 downto 0);
signal INSTRUCCION : STD_LOGIC_VECTOR (31 downto 0);
signal OP1 : STD_LOGIC_VECTOR (31 downto 0);
signal OP2 : STD_LOGIC_VECTOR (31 downto 0);
signal OP2_Tipo_I : STD_LOGIC_VECTOR (31 downto 0);
signal OP2_Tipo_R : STD_LOGIC_VECTOR (31 downto 0);
signal OPERACION : STD_LOGIC_VECTOR (3 downto 0);
signal PC_ACTUAL : STD_LOGIC_VECTOR (12 downto 0);
signal PC_SIG : STD_LOGIC_VECTOR (31 downto 0);
signal RESULTADO : STD_LOGIC_VECTOR (31 downto 0);

---- Declaration for Dangling input ----
signal Dangling_Input_Signal : STD_LOGIC;

begin

----  Component instantiations  ----

U1 : BancoDeRegistros
  port map(
       a1(0) => INSTRUCCION(15),
       a1(1) => INSTRUCCION(16),
       a1(2) => INSTRUCCION(17),
       a1(3) => INSTRUCCION(18),
       a1(4) => INSTRUCCION(19),
       a2(0) => INSTRUCCION(20),
       a2(1) => INSTRUCCION(21),
       a2(2) => INSTRUCCION(22),
       a2(3) => INSTRUCCION(23),
       a2(4) => INSTRUCCION(24),
       ad(0) => INSTRUCCION(7),
       ad(1) => INSTRUCCION(8),
       ad(2) => INSTRUCCION(9),
       ad(3) => INSTRUCCION(10),
       ad(4) => INSTRUCCION(11),
       clk => CLK,
       di => DATO_IN,
       do1 => OP1,
       do2 => OP2_Tipo_R,
       we => NET2416
  );

U10 : MUXInmediato5
  port map(
       entrada_I(0) => INSTRUCCION(20),
       entrada_I(1) => INSTRUCCION(21),
       entrada_I(2) => INSTRUCCION(22),
       entrada_I(3) => INSTRUCCION(23),
       entrada_I(4) => INSTRUCCION(24),
       entrada_S(0) => INSTRUCCION(7),
       entrada_S(1) => INSTRUCCION(8),
       entrada_S(2) => INSTRUCCION(9),
       entrada_S(3) => INSTRUCCION(10),
       entrada_S(4) => INSTRUCCION(11),
       mem_write => mem_write,
       salida => INM
  );

U11 : ContadorPrograma
  port map(
       pc_siguiente(0) => PC_SIG(19),
       pc_siguiente(1) => PC_SIG(20),
       pc_siguiente(2) => PC_SIG(21),
       pc_siguiente(3) => PC_SIG(22),
       pc_siguiente(4) => PC_SIG(23),
       pc_siguiente(5) => PC_SIG(24),
       pc_siguiente(6) => PC_SIG(25),
       pc_siguiente(7) => PC_SIG(26),
       pc_siguiente(8) => PC_SIG(27),
       pc_siguiente(9) => PC_SIG(28),
       pc_siguiente(10) => PC_SIG(29),
       pc_siguiente(11) => PC_SIG(30),
       pc_siguiente(12) => PC_SIG(31),
       clk => CLK,
       pc_actual => PC_ACTUAL,
       reset => RESET_PC
  );

U12 : MUXSalto
  port map(
       desplazamiento(0) => INMEDIATO(19),
       desplazamiento(1) => INMEDIATO(20),
       desplazamiento(2) => INMEDIATO(21),
       desplazamiento(3) => INMEDIATO(22),
       desplazamiento(4) => INMEDIATO(23),
       desplazamiento(5) => INMEDIATO(24),
       desplazamiento(6) => INMEDIATO(25),
       desplazamiento(7) => INMEDIATO(26),
       desplazamiento(8) => INMEDIATO(27),
       desplazamiento(9) => INMEDIATO(28),
       desplazamiento(10) => INMEDIATO(29),
       desplazamiento(11) => INMEDIATO(30),
       desplazamiento(12) => INMEDIATO(31),
       salida(0) => INCREMENTO(19),
       salida(1) => INCREMENTO(20),
       salida(2) => INCREMENTO(21),
       salida(3) => INCREMENTO(22),
       salida(4) => INCREMENTO(23),
       salida(5) => INCREMENTO(24),
       salida(6) => INCREMENTO(25),
       salida(7) => INCREMENTO(26),
       salida(8) => INCREMENTO(27),
       salida(9) => INCREMENTO(28),
       salida(10) => INCREMENTO(29),
       salida(11) => INCREMENTO(30),
       salida(12) => INCREMENTO(31),
       salto => Salto
  );

U13 : Ordenar_ExtSigno
  port map(
       inferiores(0) => INSTRUCCION(7),
       inferiores(1) => INSTRUCCION(8),
       inferiores(2) => INSTRUCCION(9),
       inferiores(3) => INSTRUCCION(10),
       inferiores(4) => INSTRUCCION(11),
       inmediato(0) => INMEDIATO(19),
       inmediato(1) => INMEDIATO(20),
       inmediato(2) => INMEDIATO(21),
       inmediato(3) => INMEDIATO(22),
       inmediato(4) => INMEDIATO(23),
       inmediato(5) => INMEDIATO(24),
       inmediato(6) => INMEDIATO(25),
       inmediato(7) => INMEDIATO(26),
       inmediato(8) => INMEDIATO(27),
       inmediato(9) => INMEDIATO(28),
       inmediato(10) => INMEDIATO(29),
       inmediato(11) => INMEDIATO(30),
       inmediato(12) => INMEDIATO(31),
       superiores(0) => INSTRUCCION(25),
       superiores(1) => INSTRUCCION(26),
       superiores(2) => INSTRUCCION(27),
       superiores(3) => INSTRUCCION(28),
       superiores(4) => INSTRUCCION(29),
       superiores(5) => INSTRUCCION(30),
       superiores(6) => INSTRUCCION(31)
  );

U14 : SumadorPC
  port map(
       incremento(0) => INCREMENTO(19),
       incremento(1) => INCREMENTO(20),
       incremento(2) => INCREMENTO(21),
       incremento(3) => INCREMENTO(22),
       incremento(4) => INCREMENTO(23),
       incremento(5) => INCREMENTO(24),
       incremento(6) => INCREMENTO(25),
       incremento(7) => INCREMENTO(26),
       incremento(8) => INCREMENTO(27),
       incremento(9) => INCREMENTO(28),
       incremento(10) => INCREMENTO(29),
       incremento(11) => INCREMENTO(30),
       incremento(12) => INCREMENTO(31),
       pc_siguiente(0) => PC_SIG(19),
       pc_siguiente(1) => PC_SIG(20),
       pc_siguiente(2) => PC_SIG(21),
       pc_siguiente(3) => PC_SIG(22),
       pc_siguiente(4) => PC_SIG(23),
       pc_siguiente(5) => PC_SIG(24),
       pc_siguiente(6) => PC_SIG(25),
       pc_siguiente(7) => PC_SIG(26),
       pc_siguiente(8) => PC_SIG(27),
       pc_siguiente(9) => PC_SIG(28),
       pc_siguiente(10) => PC_SIG(29),
       pc_siguiente(11) => PC_SIG(30),
       pc_siguiente(12) => PC_SIG(31),
       pc_actual => PC_ACTUAL
  );

Salto <= NET2928 and branch;

NET2928 <= (RESULTADO(0) and not br_neg) or (NET3043 and br_neg);

NET3043 <= not(RESULTADO(0));

U18 : MemCollatz
  port map(
       direccion => PC_ACTUAL,
       instruccion => INSTRUCCION
  );

U19 : MemFibonacci30
  port map(
       direccion(0) => Dangling_Input_Signal,
       direccion(1) => Dangling_Input_Signal,
       direccion(2) => Dangling_Input_Signal,
       direccion(3) => Dangling_Input_Signal,
       direccion(4) => Dangling_Input_Signal,
       direccion(5) => Dangling_Input_Signal,
       direccion(6) => Dangling_Input_Signal,
       direccion(7) => Dangling_Input_Signal,
       direccion(8) => Dangling_Input_Signal,
       direccion(9) => Dangling_Input_Signal,
       direccion(10) => Dangling_Input_Signal,
       direccion(11) => Dangling_Input_Signal,
       direccion(12) => Dangling_Input_Signal
  );

U2 : ALU
  port map(
       ALU_OP => OPERACION,
       OP1 => OP1,
       OP2 => OP2,
       RESULTADO => RESULTADO
  );

U3 : ControladorTipoR
  port map(
       funct3(0) => INSTRUCCION(12),
       funct3(1) => INSTRUCCION(13),
       funct3(2) => INSTRUCCION(14),
       funct7(0) => INSTRUCCION(25),
       funct7(1) => INSTRUCCION(26),
       funct7(2) => INSTRUCCION(27),
       funct7(3) => INSTRUCCION(28),
       funct7(4) => INSTRUCCION(29),
       funct7(5) => INSTRUCCION(30),
       funct7(6) => INSTRUCCION(31),
       opcode(0) => INSTRUCCION(0),
       opcode(1) => INSTRUCCION(1),
       opcode(2) => INSTRUCCION(2),
       opcode(3) => INSTRUCCION(3),
       opcode(4) => INSTRUCCION(4),
       opcode(5) => INSTRUCCION(5),
       opcode(6) => INSTRUCCION(6),
       alu_src => alu_src,
       br_neg => br_neg,
       branch => branch,
       mem_read => mem_read,
       mem_to_reg => mem_to_reg,
       mem_write => mem_write,
       operacion => OPERACION,
       we => NET2416
  );

U4 : MUX2a1
  port map(
       alu_src => alu_src,
       entrada_I => OP2_Tipo_I,
       entrada_R => OP2_Tipo_R,
       salida => OP2
  );

U5 : ExtensorSigno
  port map(
       inmediato => Imm,
       salida => OP2_Tipo_I
  );

U6 : MemoriaDatos
  port map(
       clk => CLK,
       di => OP2_Tipo_R,
       direccion => RESULTADO,
       do => DATO_MEM,
       mem_read => mem_read,
       mem_write => mem_write
  );

U7 : MUXMemoria
  port map(
       entrada_ALU => RESULTADO,
       entrada_MEM => DATO_MEM,
       mem_to_reg => mem_to_reg,
       salida => DATO_IN
  );

U8 : ConcatenadorInmediato
  port map(
       superiores(0) => INSTRUCCION(25),
       superiores(1) => INSTRUCCION(26),
       superiores(2) => INSTRUCCION(27),
       superiores(3) => INSTRUCCION(28),
       superiores(4) => INSTRUCCION(29),
       superiores(5) => INSTRUCCION(30),
       superiores(6) => INSTRUCCION(31),
       inferiores => INM,
       inmediato => Imm
  );

U9 : MemoriaPrograma
  port map(
       direccion(0) => Dangling_Input_Signal,
       direccion(1) => Dangling_Input_Signal,
       direccion(2) => Dangling_Input_Signal,
       direccion(3) => Dangling_Input_Signal,
       direccion(4) => Dangling_Input_Signal,
       direccion(5) => Dangling_Input_Signal,
       direccion(6) => Dangling_Input_Signal,
       direccion(7) => Dangling_Input_Signal,
       direccion(8) => Dangling_Input_Signal,
       direccion(9) => Dangling_Input_Signal,
       direccion(10) => Dangling_Input_Signal,
       direccion(11) => Dangling_Input_Signal,
       direccion(12) => Dangling_Input_Signal
  );


---- Dangling input signal assignment ----

Dangling_Input_Signal <= DANGLING_INPUT_CONSTANT;

end main;
