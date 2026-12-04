library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity SumadorPC is
    Port (
        pc_actual    : in  STD_LOGIC_VECTOR(12 downto 0);
        incremento   : in  STD_LOGIC_VECTOR(12 downto 0);
        pc_siguiente : out STD_LOGIC_VECTOR(12 downto 0)
    );
end SumadorPC;

architecture Behavioral of SumadorPC is
begin
    -- Suma al PC los 4 bytes o el desplazamiento del salto
    pc_siguiente <= std_logic_vector(unsigned(pc_actual) + unsigned(incremento));
end Behavioral;