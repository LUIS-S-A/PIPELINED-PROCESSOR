library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity MemoriaDatos is
    generic (BYTES : positive := 4096);
    port (
        clk, we, re : in  std_logic;
        funct3      : in  std_logic_vector(2 downto 0);
        a, di       : in  std_logic_vector(31 downto 0);
        dato        : out std_logic_vector(31 downto 0)
    );
end entity MemoriaDatos;

architecture Memoria of MemoriaDatos is
    type memoria_t is array (0 to BYTES - 1) of std_logic_vector(7 downto 0);
    signal ram : memoria_t := (others => (others => '0'));

    function binario(valor : std_logic_vector) return boolean is
    begin
        for i in valor'range loop
            if valor(i) /= '0' and valor(i) /= '1' then
                return false;
            end if;
        end loop;
        return true;
    end function;

    function ancho_lectura(codigo : std_logic_vector(2 downto 0)) return natural is
    begin
        case codigo is
            when "000" | "100" => return 1;
            when "001" | "101" => return 2;
            when "010" => return 4;
            when others => return 0;
        end case;
    end function;

    function ancho_escritura(codigo : std_logic_vector(2 downto 0)) return natural is
    begin
        case codigo is
            when "000" => return 1;
            when "001" => return 2;
            when "010" => return 4;
            when others => return 0;
        end case;
    end function;

    -- Se llama solo despues de comprobar que todos los bits son binarios.
    function en_rango(direccion : std_logic_vector(31 downto 0);
                      ancho : positive) return boolean is
    begin
        if ancho > BYTES then
            return false;
        end if;
        return unsigned(direccion) <= to_unsigned(BYTES - ancho, 32);
    end function;
begin
    process(a, funct3, re, ram)
        variable ancho : natural range 0 to 4;
        variable indice : natural;
        variable lectura : std_logic_vector(31 downto 0);
    begin
        dato <= (others => '0');
        if re = '1' then
            dato <= (others => 'X');
            ancho := ancho_lectura(funct3);
            if ancho /= 0 and binario(a) and en_rango(a, ancho) then
                indice := to_integer(unsigned(a));
                lectura := (others => '0');
                for i in 0 to ancho - 1 loop
                    lectura(8 * i + 7 downto 8 * i) := ram(indice + i);
                end loop;
                case funct3 is
                    when "000" =>
                        dato <= std_logic_vector(resize(signed(lectura(7 downto 0)), 32));
                    when "001" =>
                        dato <= std_logic_vector(resize(signed(lectura(15 downto 0)), 32));
                    when others =>
                        dato <= lectura;
                end case;
            end if;
        end if;
    end process;

    -- Control, immediate selection and the ALU settle over several delta
    -- cycles after a PC edge.  Diagnose only the final active read, not those
    -- harmless intermediate combinations.
    postponed process(a, funct3, re)
        variable ancho : natural range 0 to 4;
    begin
        if re = '1' then
            ancho := ancho_lectura(funct3);
            if ancho = 0 then
                assert false report "MemoriaDatos: funct3 de lectura invalido"
                    severity failure;
            elsif binario(a) and not en_rango(a, ancho) then
                assert false report "MemoriaDatos: lectura fuera de rango"
                    severity failure;
            end if;
        end if;
    end postponed process;

    process(clk)
        variable ancho : natural range 0 to 4;
        variable indice : natural;
    begin
        if rising_edge(clk) then
            if we = '1' then
                ancho := ancho_escritura(funct3);
                if ancho = 0 then
                    assert false report "MemoriaDatos: funct3 de escritura invalido"
                        severity failure;
                elsif not binario(a) then
                    assert false report "MemoriaDatos: direccion de escritura indeterminada"
                        severity failure;
                elsif not en_rango(a, ancho) then
                    assert false report "MemoriaDatos: escritura fuera de rango"
                        severity failure;
                else
                    indice := to_integer(unsigned(a));
                    for i in 0 to ancho - 1 loop
                        ram(indice + i) <= di(8 * i + 7 downto 8 * i);
                    end loop;
                end if;
            end if;
        end if;
    end process;
end architecture Memoria;
