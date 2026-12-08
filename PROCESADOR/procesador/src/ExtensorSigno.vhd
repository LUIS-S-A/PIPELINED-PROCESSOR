library IEEE;

use IEEE.STD_LOGIC_1164.ALL;

entity ExtensorSigno is
	Port ( 
       
		entrada : in  STD_LOGIC_VECTOR (11 downto 0);

  		salida  : out STD_LOGIC_VECTOR (31 downto 0)
	);
end ExtensorSigno;

architecture Behavioral of ExtensorSigno is

begin

	-- Extiende el signo entrada(11) de 12 a 32 bits.
	-- Los veinte bits superiores conservan ese signo.

	salida <= (31 downto 12 => entrada(11)) & entrada;


end Behavioral;