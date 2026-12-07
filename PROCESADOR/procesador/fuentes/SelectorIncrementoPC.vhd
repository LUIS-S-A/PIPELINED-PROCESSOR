library ieee;
use ieee.std_logic_1164.all;

entity SelectorIncrementoPC is
    port (
        desplazamiento : in  std_logic_vector(31 downto 0);
        salto          : in  std_logic;
        incremento     : out std_logic_vector(31 downto 0)
    );
end entity SelectorIncrementoPC;

architecture Combinacional of SelectorIncrementoPC is
begin
    with salto select incremento <=
        x"00000004" when '0',
        desplazamiento when '1',
        (others => 'X') when others;
end architecture Combinacional;
