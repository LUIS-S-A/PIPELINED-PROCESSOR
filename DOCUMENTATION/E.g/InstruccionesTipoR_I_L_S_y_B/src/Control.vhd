LIBRARY IEEE;
USE IEEE.STD_LOGIC_1164.ALL;

entity ControladorTipoR is
    Port (
        opcode       : in  STD_LOGIC_VECTOR(6 downto 0);
        funct3       : in  STD_LOGIC_VECTOR(2 downto 0);
        funct7       : in  STD_LOGIC_VECTOR(6 downto 0);
        operacion    : out STD_LOGIC_VECTOR(3 downto 0);
        we           : out STD_LOGIC;
        alu_src      : out STD_LOGIC; -- 0: rs2, 1: inmediato
        mem_read     : out STD_LOGIC; -- lectura de memoria (LB/LH/LW/LBU/LHU)
        mem_write    : out STD_LOGIC; -- escritura en memoria (SB/SH/SW)
        mem_to_reg   : out STD_LOGIC; -- 0: ALU, 1: memoria
        branch       : out STD_LOGIC; -- habilita salto tipo B
        br_neg       : out STD_LOGIC  -- invierte la condicion para BNE/BGE/BGEU
    );
end ControladorTipoR;

architecture Behavioral of ControladorTipoR is
begin
    process(opcode, funct3, funct7)
    begin
        -- Valores por defecto
        operacion  <= "1111";
        we         <= '0';
        alu_src    <= '0';
        mem_read   <= '0';
        mem_write  <= '0';
        mem_to_reg <= '0';
        branch     <= '0';
        br_neg     <= '0';

        -- Instrucciones tipo R (originales)
        if opcode = "0110011" then
            case funct3 is
                when "000" =>
                    if funct7 = "0000000" then
                        operacion <= "0000"; -- ADD
                        we <= '1';
                    elsif funct7 = "0100000" then
                        operacion <= "0001"; -- SUB
                        we <= '1';
                    end if;
                when "001" =>
                    if funct7 = "0000000" then
                        operacion <= "0010"; -- SLL
                        we <= '1';
                    end if;
                when "010" =>
                    if funct7 = "0000000" then
                        operacion <= "0100"; -- SLT
                        we <= '1';
                    end if;
                when "011" =>
                    if funct7 = "0000000" then
                        operacion <= "0110"; -- SLTU
                        we <= '1';
                    end if;
                when "100" =>
                    if funct7 = "0000000" then
                        operacion <= "1000"; -- XOR
                        we <= '1';
                    end if;
                when "101" =>
                    if funct7 = "0000000" then
                        operacion <= "1010"; -- SRL
                        we <= '1';
                    elsif funct7 = "0100000" then
                        operacion <= "1011"; -- SRA
                        we <= '1';
                    end if;
                when "110" =>
                    if funct7 = "0000000" then
                        operacion <= "1100"; -- OR
                        we <= '1';
                    end if;
                when "111" =>
                    if funct7 = "0000000" then
                        operacion <= "1110"; -- AND
                        we <= '1';
                    end if;
                when others => null;
            end case;

        -- Instrucciones tipo I
        elsif opcode = "0010011" then
            alu_src <= '1';
            case funct3 is
                when "000" => operacion <= "0000"; we <= '1'; -- ADDI
                when "010" => operacion <= "0100"; we <= '1'; -- SLTI
                when "011" => operacion <= "0110"; we <= '1'; -- SLTIU
                when "100" => operacion <= "1000"; we <= '1'; -- XORI
                when "110" => operacion <= "1100"; we <= '1'; -- ORI
                when "111" => operacion <= "1110"; we <= '1'; -- ANDI
                when "001" =>
                    if funct7 = "0000000" then
                        operacion <= "0010"; we <= '1'; -- SLLI
                    end if;
                when "101" =>
                    if funct7 = "0000000" then
                        operacion <= "1010"; we <= '1'; -- SRLI
                    elsif funct7 = "0100000" then
                        operacion <= "1011"; we <= '1'; -- SRAI
                    end if;
                when others => null;
            end case;

        -- Cargas: LB, LH, LW, LBU, LHU
        elsif opcode = "0000011" then
            case funct3 is
                when "000" | "001" | "010" | "100" | "101" =>
                    operacion  <= "0000"; -- direccion = rs1 + inmediato
                    alu_src    <= '1';
                    if funct3 = "010" then
                        mem_read   <= '1';
                        mem_to_reg <= '1';
                        we         <= '1';
                    end if;
                when others => null;
            end case;

        -- Almacenamientos: SB, SH, SW
        elsif opcode = "0100011" then
            case funct3 is
                when "000" | "001" | "010" =>
                    operacion <= "0000"; -- direccion = rs1 + inmediato
                    alu_src   <= '1';
                    if funct3 = "010" then
                        mem_write <= '1';
                    end if;
                    we        <= '0';
                when others => null;
            end case;

        -- Instrucciones tipo B: saltos condicionales
        -- Comparan rs1 y rs2, sin escribir registros ni memoria.
        -- La decision de salto se obtiene externamente con:
        -- branch AND (RESULTADO(0) XOR br_neg)
        elsif opcode = "1100011" then
            alu_src <= '0'; -- segundo operando: rs2
            case funct3 is
                when "000" => -- BEQ: igualdad
                    operacion <= "0111"; -- SEQ (agregar a ALU)
                    branch <= '1';
                when "001" => -- BNE: distinto
                    operacion <= "0111"; -- SEQ invertido
                    branch <= '1';
                    br_neg <= '1';
                when "100" => -- BLT: menor con signo
                    operacion <= "0100"; -- SLT
                    branch <= '1';
                when "101" => -- BGE: mayor o igual con signo
                    operacion <= "0100"; -- SLT invertido
                    branch <= '1';
                    br_neg <= '1';
                when "110" => -- BLTU: menor sin signo
                    operacion <= "0110"; -- SLTU
                    branch <= '1';
                when "111" => -- BGEU: mayor o igual sin signo
                    operacion <= "0110"; -- SLTU invertido
                    branch <= '1';
                    br_neg <= '1';
                when others => null;
            end case;
        end if;
    end process;
end Behavioral;
