library ieee;
use ieee.std_logic_1164.all;

entity SelectorInmediato is
    port (
        d0, d1 : in  std_logic_vector(4 downto 0);
        sel    : in  std_logic;
        y      : out std_logic_vector(4 downto 0)
    );
end entity SelectorInmediato;

architecture Combinacional of SelectorInmediato is
begin
    with sel select y <=
        d0 when '0',
        d1 when '1',
        (others => 'X') when others;
end architecture Combinacional;
