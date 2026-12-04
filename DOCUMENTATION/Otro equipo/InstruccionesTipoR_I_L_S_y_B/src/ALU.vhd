library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity ALU is
    Port (
        OP1       : in  STD_LOGIC_VECTOR(31 downto 0);
        OP2       : in  STD_LOGIC_VECTOR(31 downto 0);
        ALU_OP    : in  STD_LOGIC_VECTOR(3 downto 0);
        RESULTADO : out STD_LOGIC_VECTOR(31 downto 0)
    );
end ALU;

architecture Behavioral of ALU is
begin

    process(OP1, OP2, ALU_OP)
        variable desplazamiento : integer range 0 to 31;
    begin
        -- En RV32 solo se toman los 5 bits menos significativos de rs2
        desplazamiento := to_integer(unsigned(OP2(4 downto 0)));

        case ALU_OP is

            -- ADD
            when "0000" =>
                RESULTADO <= std_logic_vector(unsigned(OP1) + unsigned(OP2));

            -- SUB
            when "0001" =>
                RESULTADO <= std_logic_vector(unsigned(OP1) - unsigned(OP2));

            -- SLL
            when "0010" =>
                RESULTADO <= std_logic_vector(shift_left(unsigned(OP1), desplazamiento));

            -- SEQ (comparacion de igualdad)
            when "0111" =>
                if OP1 = OP2 then
                    RESULTADO <= x"00000001";
                else
                    RESULTADO <= x"00000000";
                end if;

            -- SLT (comparacion con signo)
            when "0100" =>
                if signed(OP1) < signed(OP2) then
                    RESULTADO <= x"00000001";
                else
                    RESULTADO <= x"00000000";
                end if;

            -- SLTU (comparacion sin signo)
            when "0110" =>
                if unsigned(OP1) < unsigned(OP2) then
                    RESULTADO <= x"00000001";
                else
                    RESULTADO <= x"00000000";
                end if;

            -- XOR
            when "1000" =>
                RESULTADO <= OP1 xor OP2;

            -- SRL
            when "1010" =>
                RESULTADO <= std_logic_vector(shift_right(unsigned(OP1), desplazamiento));

            -- SRA
            when "1011" =>
                RESULTADO <= std_logic_vector(shift_right(signed(OP1), desplazamiento));

            -- OR
            when "1100" =>
                RESULTADO <= OP1 or OP2;

            -- AND
            when "1110" =>
                RESULTADO <= OP1 and OP2;

            when others =>
                RESULTADO <= x"00000000";

        end case;
    end process;

end Behavioral;