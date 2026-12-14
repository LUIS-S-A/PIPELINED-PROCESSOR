library ieee;
use ieee.std_logic_1164.all;

entity Control is
    port (
        opcode    : in  std_logic_vector(6 downto 0);
        funct7    : in  std_logic_vector(6 downto 0);
        funct3    : in  std_logic_vector(2 downto 0);
        reset     : in  std_logic;

        operacion : out std_logic_vector(3 downto 0);
        we        : out std_logic;
        alu_src   : out std_logic;
        alu2reg   : out std_logic;
        wem       : out std_logic;
        mem_rd    : out std_logic;
        imm_rd    : out std_logic;
        branch    : out std_logic;
        br_neg    : out std_logic;
        usa_rs1   : out std_logic;
        usa_rs2   : out std_logic
    );
end entity Control;

architecture Combinacional of Control is
    -- Una sola tabla de selectores, compartida con ALU.
begin

    process(opcode, funct7, funct3, reset)
        variable campos : std_logic_vector(9 downto 0);
        variable seleccion : std_logic_vector(3 downto 0);
    begin
        operacion <= "1111";
        we <= '0';
        alu_src <= '0';
        alu2reg <= '0';
        wem <= '0';
        mem_rd <= '0';
        imm_rd <= '0';
        branch <= '0';
        br_neg <= '0';
        usa_rs1 <= '0';
        usa_rs2 <= '0';
        campos := funct7 & funct3;
        seleccion := "1111";

        if reset = '0' then
            case opcode is
                when "0110011" => -- Tipo R: validar ambos campos.
                    case campos is
                        when "0000000000" => seleccion := "0000";
                        when "0100000000" => seleccion := "0001";
                        when "0000000001" => seleccion := "0010";
                        when "0000000010" => seleccion := "0100";
                        when "0000000011" => seleccion := "0110";
                        when "0000000100" => seleccion := "1000";
                        when "0000000101" => seleccion := "1010";
                        when "0100000101" => seleccion := "1011";
                        when "0000000110" => seleccion := "1100";
                        when "0000000111" => seleccion := "1110"; 
						
						when "0000001000" => seleccion := "0011"; -- MUL
						
                        when others => null;
                    end case;
                    if seleccion /= "1111" then
                        operacion <= seleccion;
                        we <= '1';
                        alu_src <= '1';
                        alu2reg <= '1';
                        usa_rs1 <= '1';
                        usa_rs2 <= '1';
                    end if;

                when "0010011" => -- Tipo I: funct7 solo restringe shifts.
                    case funct3 is
                        when "000" => seleccion := "0000";
                        when "010" => seleccion := "0100";
                        when "011" => seleccion := "0110";
                        when "100" => seleccion := "1000";
                        when "110" => seleccion := "1100";
                        when "111" => seleccion := "1110";
                        when "001" =>
                            if funct7 = "0000000" then
                                seleccion := "0010";
                            end if;
                        when "101" =>
                            if funct7 = "0000000" then
                                seleccion := "1010";
                            elsif funct7 = "0100000" then
                                seleccion := "1011";
                            end if;
                        when others => null;
                    end case;
                    if seleccion /= "1111" then
                        operacion <= seleccion;
                        we <= '1';
                        alu2reg <= '1';
                        usa_rs1 <= '1';
                    end if;

                when "0000011" => -- Cargas: inmediato I.
                    case funct3 is
                        when "000" | "001" | "010" | "100" | "101" =>
                            operacion <= "0000";
                            we <= '1';
                            mem_rd <= '1';
                            usa_rs1 <= '1';
                        when others => null;
                    end case;

                when "0100011" => -- Almacenamientos: inmediato S.
                    case funct3 is
                        when "000" | "001" | "010" =>
                            operacion <= "0000";
                            wem <= '1';
                            imm_rd <= '1';
                            usa_rs1 <= '1';
                            usa_rs2 <= '1';
                        when others => null;
                    end case;

                when "1100011" => -- Ramas: comparar rs1 con rs2 en ALU.
                    case funct3 is
                        when "000" | "001" => seleccion := "0111";
                        when "100" | "101" => seleccion := "0100";
                        when "110" | "111" => seleccion := "0110";
                        when others => null;
                    end case;
                    if seleccion /= "1111" then
                        operacion <= seleccion;
                        alu_src <= '1';
                        imm_rd <= '1';
                        branch <= '1';
                        br_neg <= funct3(0);
                        usa_rs1 <= '1';
                        usa_rs2 <= '1';
                    end if;

                when others => null;
            end case;
        end if;
    end process;

end architecture Combinacional;