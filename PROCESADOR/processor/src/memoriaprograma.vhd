library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.textio.all;

entity MemoriaPrograma is
    generic (
        ARCHIVO  : string := "programa.hex";
        PALABRAS : positive := 1024
    );
    port (
        a           : in  std_logic_vector(31 downto 0);
        instruccion : out std_logic_vector(31 downto 0)
    );
end entity MemoriaPrograma;

architecture ROM of MemoriaPrograma is
    type memoria_t is array (0 to PALABRAS - 1) of std_logic_vector(31 downto 0);

    function binario(valor : std_logic_vector) return boolean is
    begin
        for i in valor'range loop
            if valor(i) /= '0' and valor(i) /= '1' then
                return false;
            end if;
        end loop;
        return true;
    end function;

    function hexadecimal(digito : character) return integer is
    begin
        case digito is
            when '0' to '9' =>
                return character'pos(digito) - character'pos('0');
            when 'a' to 'f' =>
                return character'pos(digito) - character'pos('a') + 10;
            when 'A' to 'F' =>
                return character'pos(digito) - character'pos('A') + 10;
            when others => return -1;
        end case;
    end function;

    function espacio(caracter : character) return boolean is
    begin
        return caracter = ' ' or caracter = character'val(9);
    end function;

    impure function cargar return memoria_t is
        file entrada : text;
        variable estado : file_open_status;
        variable linea : line;
        variable numero_linea : natural := 0;
        variable cantidad : natural := 0;
        variable primero, ultimo : integer;
        variable digito : integer;
        variable palabra : std_logic_vector(31 downto 0);
        variable memoria : memoria_t := (others => x"00000013");
    begin
        file_open(estado, entrada, ARCHIVO, read_mode);
        if estado /= open_ok then
            assert false report "MemoriaPrograma: no se puede abrir " & ARCHIVO
                severity failure;
            return (others => (others => 'X'));
        end if;

        while not endfile(entrada) loop
            readline(entrada, linea);
            numero_linea := numero_linea + 1;
            primero := linea.all'low;
            ultimo := linea.all'high;
            while primero <= ultimo loop
                exit when not espacio(linea.all(primero));
                primero := primero + 1;
            end loop;
            while ultimo >= primero loop
                exit when not espacio(linea.all(ultimo));
                ultimo := ultimo - 1;
            end loop;

            if primero <= ultimo then
                if ultimo - primero + 1 /= 8 then
                    file_close(entrada);
                    assert false report "MemoriaPrograma: " & ARCHIVO &
                        ": linea " & integer'image(numero_linea) &
                        ": se requieren exactamente ocho digitos hexadecimales"
                        severity failure;
                    return (others => (others => 'X'));
                end if;
                if cantidad >= PALABRAS then
                    file_close(entrada);
                    assert false report "MemoriaPrograma: " & ARCHIVO &
                        ": linea " & integer'image(numero_linea) &
                        ": demasiadas instrucciones"
                        severity failure;
                    return (others => (others => 'X'));
                end if;
                for i in 0 to 7 loop
                    digito := hexadecimal(linea.all(primero + i));
                    if digito < 0 then
                        file_close(entrada);
                        assert false report "MemoriaPrograma: " & ARCHIVO &
                            ": linea " & integer'image(numero_linea) &
                            ": digito hexadecimal invalido"
                            severity failure;
                        return (others => (others => 'X'));
                    end if;
                    palabra(31 - 4 * i downto 28 - 4 * i) :=
                        std_logic_vector(to_unsigned(digito, 4));
                end loop;
                memoria(cantidad) := palabra;
                cantidad := cantidad + 1;
            end if;
        end loop;
        file_close(entrada);
        if cantidad = 0 then
            assert false report "MemoriaPrograma: archivo vacio " & ARCHIVO
                severity failure;
            return (others => (others => 'X'));
        end if;
        return memoria;
    end function;

    constant contenido : memoria_t := cargar;
begin
    process(a)
    begin
        instruccion <= (others => 'X');
        if not binario(a) then
            null; -- Un PC desconocido no se convierte ni se trunca.
        elsif a(1 downto 0) /= "00" then
            assert false report "MemoriaPrograma: direccion no alineada a cuatro bytes"
                severity failure;
        elsif resize(unsigned(a), 34) > shift_left(to_unsigned(PALABRAS - 1, 34), 2) then
            assert false report "MemoriaPrograma: direccion fuera de rango"
                severity failure;
        else
            instruccion <= contenido(to_integer(unsigned(a(31 downto 2))));
        end if;
    end process;
end architecture ROM;
