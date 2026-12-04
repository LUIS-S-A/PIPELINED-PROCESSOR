library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity GeneradorInmediato is
    port (
        instruccion   : in  std_logic_vector(31 downto 0);
        desplazamiento : out std_logic_vector(31 downto 0)
    );
end entity GeneradorInmediato;

architecture Combinacional of GeneradorInmediato is
begin
    -- Camino B independiente del mux/concatenador/extensor de I y S.
    -- El cero implicito ya esta incluido: no volver a desplazar por dos.
    desplazamiento <= std_logic_vector(resize(signed(
        instruccion(31) & instruccion(7) & instruccion(30 downto 25) &
        instruccion(11 downto 8) & '0'), 32));
end architecture Combinacional;
