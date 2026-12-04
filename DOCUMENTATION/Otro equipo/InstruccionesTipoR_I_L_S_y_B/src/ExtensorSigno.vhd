library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity ExtensorSigno is
    Port (
        inmediato : in  STD_LOGIC_VECTOR(11 downto 0);
        salida    : out STD_LOGIC_VECTOR(31 downto 0)
    );
end ExtensorSigno;

architecture Behavioral of ExtensorSigno is
begin
    -- Conserva los 12 bits y repite el bit de signo hasta 32 bits
    salida(11 downto 0)  <= inmediato;
    salida(31 downto 12) <= (others => inmediato(11));
end Behavioral;
