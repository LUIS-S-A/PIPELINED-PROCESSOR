library ieee;
use ieee.std_logic_1164.all;

entity LogicaSalto is
    port (
        branch, br_neg, comparacion : in  std_logic;
        salto                      : out std_logic
    );
end entity LogicaSalto;

architecture Combinacional of LogicaSalto is
begin
    salto <= branch and (comparacion xor br_neg);
end architecture Combinacional;
