library ieee;
use ieee.std_logic_1164.all;

entity ControlFlujo is
    port (
        pc_if, pc_ex, desplazamiento_ex : in std_logic_vector(31 downto 0);
        fallo_ex : in std_logic_vector(1 downto 0);
        reset, pausa, valida_ex, branch_ex, br_neg_ex, comparacion_ex : in std_logic;
        valida_mem, wem_mem, mem_rd_mem, valida_wb, we_wb : in std_logic;
        pc_siguiente : out std_logic_vector(31 downto 0);
        salto_tomado, habilitar_pc, descartar, burbuja_ex : out std_logic;
        escribir_registro, escribir_memoria, leer_memoria : out std_logic
    );
end entity;

architecture Combinacional of ControlFlujo is
    signal redirigir : std_logic;
    signal base, incremento : std_logic_vector(31 downto 0);
begin
    -- Diagnosticar solo una busqueda que sobrevive al descarte de su rama anterior.
    postponed process(reset, valida_ex, fallo_ex)
    begin
        if reset='0' and valida_ex='1' then
            assert fallo_ex/="01" report "MemoriaPrograma: direccion no alineada a cuatro bytes" severity failure;
            assert fallo_ex/="10" report "MemoriaPrograma: direccion fuera de rango" severity failure;
        end if;
    end postponed process;
    redirigir <= valida_ex and branch_ex and (comparacion_ex xor br_neg_ex) and not reset;
    salto_tomado <= redirigir;
    -- Un salto tiene prioridad sobre la pausa; los anteriores continuan avanzando.
    habilitar_pc <= (redirigir or not pausa) and not reset;
    descartar <= redirigir;
    burbuja_ex <= redirigir or pausa;
    escribir_registro <= valida_wb and we_wb and not reset;
    escribir_memoria <= valida_mem and wem_mem and not reset;
    leer_memoria <= valida_mem and mem_rd_mem and not reset;
    selector_base: entity work.Mux32(Combinacional)
        port map(d0=>pc_if, d1=>pc_ex, sel=>redirigir, y=>base);
    selector_incremento: entity work.SelectorIncrementoPC(Combinacional)
        port map(desplazamiento=>desplazamiento_ex, salto=>redirigir, incremento=>incremento);
    sumador: entity work.SumadorPC(Combinacional)
        port map(pc_actual=>base, incremento=>incremento, pc_siguiente=>pc_siguiente);
end architecture;
