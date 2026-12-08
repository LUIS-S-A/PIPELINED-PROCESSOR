library ieee;
use ieee.std_logic_1164.all;

entity UnidadReenvio is
    port (
        rs1_ex, rs2_ex, rd_mem, rd_wb : in std_logic_vector(4 downto 0);
        op1_ex, op2_ex, resultado_mem, dato_escritura_wb : in std_logic_vector(31 downto 0);
        valida_mem, we_mem, mem_rd_mem, valida_wb, we_wb : in std_logic;
        op1_reenviado, op2_reenviado : out std_logic_vector(31 downto 0)
    );
end entity;

architecture Combinacional of UnidadReenvio is
    function escribible(rd : std_logic_vector(4 downto 0)) return boolean is
    begin
        return rd/="00000" and rd/="11100" and rd/="11101";
    end function;
begin
    process(rs1_ex, rs2_ex, rd_mem, rd_wb, op1_ex, op2_ex,
            resultado_mem, dato_escritura_wb, valida_mem, we_mem,
            mem_rd_mem, valida_wb, we_wb)
        variable disponible_mem, disponible_wb : boolean;
    begin
        disponible_mem := valida_mem='1' and we_mem='1' and mem_rd_mem='0' and escribible(rd_mem);
        disponible_wb := valida_wb='1' and we_wb='1' and escribible(rd_wb);
        op1_reenviado <= op1_ex;
        op2_reenviado <= op2_ex;
        -- El productor mas joven tiene prioridad. Una carga no ofrece su direccion.
        if disponible_mem and rd_mem=rs1_ex then
            op1_reenviado <= resultado_mem;
        elsif disponible_wb and rd_wb=rs1_ex then
            op1_reenviado <= dato_escritura_wb;
        end if;
        if disponible_mem and rd_mem=rs2_ex then
            op2_reenviado <= resultado_mem;
        elsif disponible_wb and rd_wb=rs2_ex then
            op2_reenviado <= dato_escritura_wb;
        end if;
    end process;
end architecture;
