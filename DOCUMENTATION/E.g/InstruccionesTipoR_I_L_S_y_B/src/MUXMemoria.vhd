library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity MUXMemoria is
    Port (
        entrada_ALU : in  STD_LOGIC_VECTOR(31 downto 0);
        entrada_MEM : in  STD_LOGIC_VECTOR(31 downto 0);
        mem_to_reg  : in  STD_LOGIC;
        salida      : out STD_LOGIC_VECTOR(31 downto 0)
    );
end MUXMemoria;

architecture Behavioral of MUXMemoria is
begin
    -- 0: resultado de ALU; 1: dato de memoria
    salida <= entrada_ALU when mem_to_reg = '0' else entrada_MEM;
end Behavioral;
