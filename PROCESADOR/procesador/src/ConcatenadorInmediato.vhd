library ieee;

use ieee.std_logic_1164.all;


entity ConcatenadorInmediato is

	port (
	bits_altos : in  std_logic_vector(6 downto 0);  -- 7 bits
	bits_bajos : in  std_logic_vector(4 downto 0);  -- 5 bits

	salida     : out std_logic_vector(11 downto 0)  -- 12 bits en total

	);

end entity ConcatenadorInmediato;

architecture Combinacional of ConcatenadorInmediato is

begin
	-- El operador '&' une ambos vectores en el orden correcto
    
	salida <= bits_altos & bits_bajos;

end architecture Combinacional;