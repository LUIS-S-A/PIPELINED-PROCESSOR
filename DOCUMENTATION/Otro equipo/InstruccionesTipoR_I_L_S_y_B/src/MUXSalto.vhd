library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity MUXSalto is
    Port (
        desplazamiento : in  STD_LOGIC_VECTOR(12 downto 0);
        salto          : in  STD_LOGIC;
        salida         : out STD_LOGIC_VECTOR(12 downto 0)
    );
end MUXSalto;

architecture Behavioral of MUXSalto is
begin
    -- 0: avanzar 4 bytes; 1: desplazamiento del salto
    salida <= "0000000000100" when salto = '0' else desplazamiento;
end Behavioral;