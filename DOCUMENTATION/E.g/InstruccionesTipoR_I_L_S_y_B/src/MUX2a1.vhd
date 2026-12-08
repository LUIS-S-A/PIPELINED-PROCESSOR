library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity MUX2a1 is
    Port (
        entrada_R : in  STD_LOGIC_VECTOR(31 downto 0);
        entrada_I : in  STD_LOGIC_VECTOR(31 downto 0);
        alu_src   : in  STD_LOGIC;
        salida    : out STD_LOGIC_VECTOR(31 downto 0)
    );
end MUX2a1;

architecture Behavioral of MUX2a1 is
begin
    -- 0: dato de rs2; 1: inmediato extendido
    salida <= entrada_R when alu_src = '0' else entrada_I;
end Behavioral;
