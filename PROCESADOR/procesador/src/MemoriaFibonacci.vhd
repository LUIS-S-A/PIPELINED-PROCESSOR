library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- Programa generado por C2HDL (RISC-V): 32 palabra(s) de 32 bits.
-- ROM combinacional de 256 palabras, direccionada por byte, sin archivos.
entity MemoriaFibonacci is
    port (
        a           : in  std_logic_vector(31 downto 0);
        instruccion : out std_logic_vector(31 downto 0)
    );
end entity MemoriaFibonacci;

architecture ROM of MemoriaFibonacci is
    type memoria_t is array (0 to 255) of std_logic_vector(31 downto 0);
    constant contenido : memoria_t := (
         0 => x"00800293", -- 0x00: addi x5, x0, 8
         1 => x"00200313", -- 0x04: addi x6, x0, 2
         2 => x"00600393", -- 0x08: addi x7, x0, 6
         3 => x"00400E13", -- 0x0C: addi x28, x0, 4
         4 => x"000E0E93", -- 0x10: addi x29, x28, 0
         5 => x"00000F13", -- 0x14: addi x30, x0, 0
         6 => x"005ED863", -- 0x18: bge x29, x5, else_1
         7 => x"00028F13", -- 0x1C: addi x30, x5, 0
         8 => x"000E0293", -- 0x20: addi x5, x28, 0
         9 => x"000F0E13", -- 0x24: addi x28, x30, 0
        10 => x"006E5863", -- 0x28: bge x28, x6, else_2
        11 => x"00030F13", -- 0x2C: addi x30, x6, 0
        12 => x"000E0313", -- 0x30: addi x6, x28, 0
        13 => x"000F0E13", -- 0x34: addi x28, x30, 0
        14 => x"007E5863", -- 0x38: bge x28, x7, else_3
        15 => x"00038F13", -- 0x3C: addi x30, x7, 0
        16 => x"000E0393", -- 0x40: addi x7, x28, 0
        17 => x"000F0E13", -- 0x44: addi x28, x30, 0
        18 => x"00535863", -- 0x48: bge x6, x5, else_4
        19 => x"00028F13", -- 0x4C: addi x30, x5, 0
        20 => x"00030293", -- 0x50: addi x5, x6, 0
        21 => x"000F0313", -- 0x54: addi x6, x30, 0
        22 => x"0063D863", -- 0x58: bge x7, x6, else_5
        23 => x"00030F13", -- 0x5C: addi x30, x6, 0
        24 => x"00038313", -- 0x60: addi x6, x7, 0
        25 => x"000F0393", -- 0x64: addi x7, x30, 0
        26 => x"00535863", -- 0x68: bge x6, x5, else_6
        27 => x"00028F13", -- 0x6C: addi x30, x5, 0
        28 => x"00030293", -- 0x70: addi x5, x6, 0
        29 => x"000F0313", -- 0x74: addi x6, x30, 0
        30 => x"00028513", -- 0x78: addi a0, x5, 0
        31 => x"0000006F", -- 0x7C: jal x0, fin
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
            assert false report "MemoriaFibonacci: direccion no alineada"
                severity failure;
        elsif unsigned(a) > to_unsigned(1020, 32) then
            assert false report "MemoriaFibonacci: direccion fuera de rango"
                severity failure;
        else
            instruccion <= contenido(to_integer(unsigned(a(9 downto 2))));
        end if;
    end process;
end architecture ROM;
