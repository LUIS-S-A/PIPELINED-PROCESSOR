library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity ConcatenadorInmediato is
    Port (
        superiores : in  STD_LOGIC_VECTOR(6 downto 0);
        inferiores : in  STD_LOGIC_VECTOR(4 downto 0);
        inmediato  : out STD_LOGIC_VECTOR(11 downto 0)
    );
end ConcatenadorInmediato;

architecture Behavioral of ConcatenadorInmediato is
begin
    -- Une los 7 bits superiores con los 5 inferiores
    inmediato <= superiores & inferiores;
end Behavioral;
