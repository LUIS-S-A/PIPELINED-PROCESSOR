library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity Ordenar_ExtSigno is
    Port (
        superiores : in  STD_LOGIC_VECTOR(6 downto 0);
        inferiores : in  STD_LOGIC_VECTOR(4 downto 0);
        inmediato  : out STD_LOGIC_VECTOR(12 downto 0)
    );
end Ordenar_ExtSigno;

architecture Behavioral of Ordenar_ExtSigno is
begin
    -- Ordena los campos del inmediato tipo B y agrega el cero final
    inmediato <= superiores(6) & inferiores(0) &
                 superiores(5 downto 0) & inferiores(4 downto 1) & '0';
end Behavioral;