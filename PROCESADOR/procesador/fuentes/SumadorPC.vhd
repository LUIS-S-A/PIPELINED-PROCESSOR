library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity SumadorPC is
    port (
        pc_actual, incremento : in  std_logic_vector(31 downto 0);
        pc_siguiente          : out std_logic_vector(31 downto 0)
    );
end entity SumadorPC;

architecture Combinacional of SumadorPC is
begin
    -- Suma modular: el desplazamiento B ya esta extendido a 32 bits.
    pc_siguiente <= std_logic_vector(unsigned(pc_actual) + unsigned(incremento));
end architecture Combinacional;
