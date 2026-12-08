library ieee;
use ieee.std_logic_1164.all;

entity DeteccionRiesgos is
    port (
        valida_id, usa_rs1_id, usa_rs2_id, valida_ex, we_ex, mem_rd_ex : in std_logic;
        rs1_id, rs2_id, rd_ex : in std_logic_vector(4 downto 0);
        pausa : out std_logic
    );
end entity;

architecture Combinacional of DeteccionRiesgos is
begin
    pausa <= '1' when valida_id='1' and valida_ex='1' and we_ex='1' and mem_rd_ex='1'
        and rd_ex/="00000" and rd_ex/="11100" and rd_ex/="11101"
        and ((usa_rs1_id='1' and rs1_id=rd_ex) or (usa_rs2_id='1' and rs2_id=rd_ex))
        else '0';
end architecture;
