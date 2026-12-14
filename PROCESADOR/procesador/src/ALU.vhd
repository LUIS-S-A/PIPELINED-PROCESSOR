library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity ALU is
    port (
        operando_a : in  std_logic_vector(31 downto 0);
        operando_b : in  std_logic_vector(31 downto 0);
        operacion  : in  std_logic_vector(3 downto 0);

        resultado  : out std_logic_vector(31 downto 0)
    );
end entity ALU;

architecture Combinacional of ALU is
    function binario(valor : std_logic_vector) return boolean is
    begin
        for i in valor'range loop
            if valor(i) /= '0' and valor(i) /= '1' then
                return false;
            end if;
        end loop;
        return true;
    end function;
begin

    process(operando_a, operando_b, operacion)
		variable desplazamiento : integer range 0 to 31;
		variable producto : unsigned(63 downto 0);
    begin
        -- Solo los desplazamientos convierten los cinco bits de shamt.
        resultado <= (others => '0');
       
        case operacion is
            when "0000" => -- ADD
                resultado <= std_logic_vector(
                    unsigned(operando_a) + unsigned(operando_b)
                );

            when "0001" => -- SUB
                resultado <= std_logic_vector(
                    unsigned(operando_a) - unsigned(operando_b)
                );

            when "0010" | "1010" | "1011" => -- SLL / SRL / SRA
                if binario(operando_b(4 downto 0)) then
                    desplazamiento := to_integer(unsigned(operando_b(4 downto 0)));
                    case operacion is
                        when "0010" =>
                            resultado <= std_logic_vector(
                                shift_left(unsigned(operando_a), desplazamiento));
                        when "1010" =>
                            resultado <= std_logic_vector(
                                shift_right(unsigned(operando_a), desplazamiento));
                        when others =>
                            resultado <= std_logic_vector(
                                shift_right(signed(operando_a), desplazamiento));
                    end case;
                else
                    resultado <= (others => 'X');
                end if;

            when "0100" => -- SLT: menor que, con signo
                if not binario(operando_a) or not binario(operando_b) then
                    resultado <= (others => 'X');
                elsif signed(operando_a) < signed(operando_b) then
                    resultado <= x"00000001";
                end if;

            when "0110" => -- SLTU: menor que, sin signo
                if not binario(operando_a) or not binario(operando_b) then
                    resultado <= (others => 'X');
                elsif unsigned(operando_a) < unsigned(operando_b) then
                    resultado <= x"00000001";
                end if;

            when "0111" => -- SEQ: comparacion interna de ramas
                if not binario(operando_a) or not binario(operando_b) then
                    resultado <= (others => 'X');
                elsif operando_a = operando_b then
                    resultado <= x"00000001";
                end if;

            when "1000" => -- XOR
                resultado <= operando_a xor operando_b;

            when "1100" => -- OR
                resultado <= operando_a or operando_b;

            when "1110" => -- AND
				resultado <= operando_a and operando_b;	 
			
			when "0011" => -- MUL
    
				producto := unsigned(operando_a) *
 unsigned(operando_b);

    
				resultado <= std_logic_vector(
producto(31 downto 0)
);
			
			 
				
				
            when others =>
                null; -- Conserva el resultado predeterminado: cero.
        end case;
    end process;

end architecture Combinacional;