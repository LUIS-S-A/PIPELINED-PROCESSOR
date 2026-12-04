library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- Programa de MemCollatz de Otro equipo: guarda la trayectoria 27..1.
-- Usa ADD/ADDI/ANDI/SRLI/SW/BEQ; no requiere multiplicador ni divisor.
entity moduloMemoriaCollatz is
    port (
        a           : in  std_logic_vector(31 downto 0);
        instruccion : out std_logic_vector(31 downto 0)
    );
end entity moduloMemoriaCollatz;

architecture ROM of moduloMemoriaCollatz is
    type memoria_t is array (0 to 255) of std_logic_vector(31 downto 0);
    constant contenido : memoria_t := (
         0 => x"01B00513", -- addi x10,x0,27
         1 => x"00100293", -- addi x5,x0,1
         2 => x"00000413", -- addi x8,x0,0
         3 => x"00A42023", -- sw x10,0(x8)
         4 => x"02550463", -- beq x10,x5,+40 (fin)
         5 => x"00157313", -- andi x6,x10,1
         6 => x"00030A63", -- beq x6,x0,+20 (par)
         7 => x"00A505B3", -- add x11,x10,x10
         8 => x"00A58533", -- add x10,x11,x10
         9 => x"00150513", -- addi x10,x10,1
        10 => x"00000463", -- beq x0,x0,+8
        11 => x"00155513", -- srli x10,x10,1
        12 => x"00440413", -- addi x8,x8,4
        13 => x"FC000CE3", -- beq x0,x0,-40
        14 => x"00000063", -- beq x0,x0,0 (PC=56)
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
            assert false report "moduloMemoriaCollatz: direccion no alineada"
                severity failure;
        elsif unsigned(a) > to_unsigned(1020, 32) then
            assert false report "moduloMemoriaCollatz: direccion fuera de rango"
                severity failure;
        else
            instruccion <= contenido(to_integer(unsigned(a(9 downto 2))));
        end if;
    end process;
end architecture ROM;
