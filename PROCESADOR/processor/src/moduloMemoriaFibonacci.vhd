library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- Programa de MemFibonacci30 de Otro equipo: guarda F(0)..F(29) en RAM.
-- ROM combinacional de 256 palabras, direccionada por byte, sin archivos.
entity moduloMemoriaFibonacci is
    port (
        a           : in  std_logic_vector(31 downto 0);
        instruccion : out std_logic_vector(31 downto 0)
    );
end entity moduloMemoriaFibonacci;

architecture ROM of moduloMemoriaFibonacci is
    type memoria_t is array (0 to 255) of std_logic_vector(31 downto 0);
    constant contenido : memoria_t := (
         0 => x"00000513", -- addi x10,x0,0
         1 => x"00100593", -- addi x11,x0,1
         2 => x"01E00293", -- addi x5,x0,30
         3 => x"00000393", -- addi x7,x0,0 (contador)
         4 => x"00000413", -- addi x8,x0,0 (direccion RAM)
         5 => x"00400493", -- addi x9,x0,4
         6 => x"00A42023", -- sw x10,0(x8)
         7 => x"00B50633", -- add x12,x10,x11
         8 => x"00B00533", -- add x10,x0,x11
         9 => x"00C005B3", -- add x11,x0,x12
        10 => x"00940433", -- add x8,x8,x9
        11 => x"00138393", -- addi x7,x7,1
        12 => x"FE53C4E3", -- blt x7,x5,-24
        13 => x"00000063", -- beq x0,x0,0 (PC=52)
        others => x"00000013"
    );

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
    process(a)
    begin
        instruccion <= (others => 'X');
        if not binario(a) then
            null;
        elsif a(1 downto 0) /= "00" then
            assert false report "moduloMemoriaFibonacci: direccion no alineada"
                severity failure;
        elsif unsigned(a) > to_unsigned(1020, 32) then
            assert false report "moduloMemoriaFibonacci: direccion fuera de rango"
                severity failure;
        else
            instruccion <= contenido(to_integer(unsigned(a(9 downto 2))));
        end if;
    end process;
end architecture ROM;
