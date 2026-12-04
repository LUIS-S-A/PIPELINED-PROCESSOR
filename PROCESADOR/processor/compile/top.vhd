-- Instantanea estructural portable de src/top.bde (VHDL-93).
-- No es una salida recien generada por Bde2Vhdl. Regenerar desde top.bde
-- en Active-HDL antes de afirmar compatibilidad nativa comprobada.
library ieee;
use ieee.std_logic_1164.all;

entity top is
    port (
        clk, reset, programa_sel : in std_logic
    );
end entity top;

architecture top of top is
    signal pc_actual, pc_siguiente, incremento : std_logic_vector(31 downto 0);
    signal instruccion_fibonacci, instruccion_collatz : std_logic_vector(31 downto 0);
    signal instruccion : std_logic_vector(31 downto 0);
    signal op1, op2, operando_b : std_logic_vector(31 downto 0);
    signal op_elegida : std_logic_vector(3 downto 0);
    signal inmediato_bajo : std_logic_vector(4 downto 0);
    signal inmediato_12 : std_logic_vector(11 downto 0);
    signal inmediato, desplazamiento : std_logic_vector(31 downto 0);
    signal resultado, dato_memoria, dato_escritura : std_logic_vector(31 downto 0);
    signal we, alu_src, alu2reg, wem, mem_rd, imm_rd, branch, br_neg : std_logic;
    signal comparacion_negada, condicion_salto, salto_tomado : std_logic;
begin

    U1 : entity work.ContadorPrograma(Secuencial)
        port map (clk=>clk, reset=>reset, pc_siguiente=>pc_siguiente, pc_actual=>pc_actual);
    U2 : entity work.moduloMemoriaFibonacci(ROM)
        port map (a=>pc_actual, instruccion=>instruccion_fibonacci);
    U3 : entity work.moduloMemoriaCollatz(ROM)
        port map (a=>pc_actual, instruccion=>instruccion_collatz);
    U4 : entity work.Mux32(Combinacional)
        port map (d0=>instruccion_fibonacci, d1=>instruccion_collatz, sel=>programa_sel, y=>instruccion);

    U5 : entity work.BancoDeRegistros(BancoDeRegistros)
        port map (clk=>clk, we=>we, ad=>instruccion(11 downto 7), di=>dato_escritura,
                  a1=>instruccion(19 downto 15), do1=>op1,
                  a2=>instruccion(24 downto 20), do2=>op2);
    U6 : entity work.Control(Combinacional)
        port map (opcode=>instruccion(6 downto 0), funct7=>instruccion(31 downto 25),
                  funct3=>instruccion(14 downto 12), reset=>reset,
                  operacion=>op_elegida, we=>we, alu_src=>alu_src, alu2reg=>alu2reg,
                  wem=>wem, mem_rd=>mem_rd, imm_rd=>imm_rd, branch=>branch, br_neg=>br_neg);
    U7 : entity work.Mux5(Combinacional)
        port map (d0=>instruccion(24 downto 20), d1=>instruccion(11 downto 7), sel=>imm_rd, y=>inmediato_bajo);
    U8 : entity work.Concatenador(Combinacional)
        port map (bits_altos=>instruccion(31 downto 25), bits_bajos=>inmediato_bajo, salida=>inmediato_12);
    U9 : entity work.signExtension(Behavioral)
        port map (entrada=>inmediato_12, salida=>inmediato);
    U10 : entity work.Mux32(Combinacional)
        port map (d0=>inmediato, d1=>op2, sel=>alu_src, y=>operando_b);
    U11 : entity work.ALU(Combinacional)
        port map (operando_a=>op1, operando_b=>operando_b, operacion=>op_elegida, resultado=>resultado);
    U12 : entity work.MemoriaDatos(Memoria)
        port map (clk=>clk, we=>wem, re=>mem_rd, funct3=>instruccion(14 downto 12),
                  a=>resultado, di=>op2, dato=>dato_memoria);
    U13 : entity work.Mux32(Combinacional)
        port map (d0=>dato_memoria, d1=>resultado, sel=>alu2reg, y=>dato_escritura);

    U14 : entity work.GeneradorInmediato(Combinacional)
        port map (instruccion=>instruccion, desplazamiento=>desplazamiento);
    U15 : entity work.MuxSalto(Combinacional)
        port map (desplazamiento=>desplazamiento, salto=>salto_tomado, incremento=>incremento);
    U16 : entity work.SumadorPC(Combinacional)
        port map (pc_actual=>pc_actual, incremento=>incremento, pc_siguiente=>pc_siguiente);

    -- Primitivas visibles por separado en la BDE: U17=inv, U18=m2_1, U19=and2.
    comparacion_negada <= not resultado(0);
    condicion_salto <= (resultado(0) and not br_neg) or (comparacion_negada and br_neg);
    salto_tomado <= branch and condicion_salto;
end architecture top;
