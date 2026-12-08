library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity MUXInmediato5 is
    Port (
        entrada_I : in  STD_LOGIC_VECTOR(4 downto 0);
        entrada_S : in  STD_LOGIC_VECTOR(4 downto 0);
        mem_write : in  STD_LOGIC;
        salida    : out STD_LOGIC_VECTOR(4 downto 0)
    );
end MUXInmediato5;

architecture Behavioral of MUXInmediato5 is
begin
    -- Para tipo I y LW toma los bits 24:20; para SW toma los bits 11:7.
    salida <= entrada_I when mem_write = '0' else entrada_S;
end Behavioral;
