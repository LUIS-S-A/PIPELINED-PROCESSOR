library ieee;
use ieee.std_logic_1164.all;

entity MuxSalto is
    port (
        desplazamiento : in  std_logic_vector(31 downto 0);
        salto          : in  std_logic;
        incremento     : out std_logic_vector(31 downto 0)
    );
end entity MuxSalto;

architecture Combinacional of MuxSalto is
begin
    with salto select incremento <=
        x"00000004" when '0',
        desplazamiento when '1',
        (others => 'X') when others;
end architecture Combinacional;
