library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- Programa generado por C2HDL (RISC-V): 47 palabra(s) de 32 bits.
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
     0 => x"00000113", -- 0x00: addi sp, x0, 0
     1 => x"00900593", -- 0x04: addi x11, x0, 9
     2 => x"00B12023", -- 0x08: sw x11, 0(sp)
     3 => x"00300593", -- 0x0C: addi x11, x0, 3
     4 => x"00B12223", -- 0x10: sw x11, 4(sp)
     5 => x"00700593", -- 0x14: addi x11, x0, 7
     6 => x"00B12423", -- 0x18: sw x11, 8(sp)
     7 => x"00100593", -- 0x1C: addi x11, x0, 1
     8 => x"00B12623", -- 0x20: sw x11, 12(sp)
     9 => x"00500593", -- 0x24: addi x11, x0, 5
    10 => x"00B12823", -- 0x28: sw x11, 16(sp)
    11 => x"00500293", -- 0x2C: addi x5, x0, 5
    12 => x"00000313", -- 0x30: addi x6, x0, 0
    13 => x"00000393", -- 0x34: addi x7, x0, 0
    14 => x"FFF28593", -- 0x38: addi x11, x5, -1
    15 => x"06B3DE63", -- 0x3C: bge x7, x11, endfor_1
    16 => x"00000413", -- 0x40: addi x8, x0, 0
    17 => x"FFF28613", -- 0x44: addi x12, x5, -1
    18 => x"407605B3", -- 0x48: sub x11, x12, x7
    19 => x"06B45263", -- 0x4C: bge x8, x11, endfor_2
    20 => x"00241613", -- 0x50: slli x12, x8, 2
    21 => x"00260633", -- 0x54: add x12, x12, sp
    22 => x"00062583", -- 0x58: lw x11, 0(x12)
    23 => x"00140693", -- 0x5C: addi x13, x8, 1
    24 => x"00269693", -- 0x60: slli x13, x13, 2
    25 => x"002686B3", -- 0x64: add x13, x13, sp
    26 => x"0006A603", -- 0x68: lw x12, 0(x13)
    27 => x"02B65E63", -- 0x6C: bge x12, x11, else_3
    28 => x"00241593", -- 0x70: slli x11, x8, 2
    29 => x"002585B3", -- 0x74: add x11, x11, sp
    30 => x"0005A303", -- 0x78: lw x6, 0(x11)
    31 => x"00140613", -- 0x7C: addi x12, x8, 1
    32 => x"00261613", -- 0x80: slli x12, x12, 2
    33 => x"00260633", -- 0x84: add x12, x12, sp
    34 => x"00062583", -- 0x88: lw x11, 0(x12)
    35 => x"00241613", -- 0x8C: slli x12, x8, 2
    36 => x"00260633", -- 0x90: add x12, x12, sp
    37 => x"00B62023", -- 0x94: sw x11, 0(x12)
    38 => x"00140593", -- 0x98: addi x11, x8, 1
    39 => x"00259593", -- 0x9C: slli x11, x11, 2
    40 => x"002585B3", -- 0xA0: add x11, x11, sp
    41 => x"0065A023", -- 0xA4: sw x6, 0(x11)
    42 => x"00140413", -- 0xA8: addi x8, x8, 1
    43 => x"F8000CE3", -- 0xAC: beq x0, x0, for_2
    44 => x"00138393", -- 0xB0: addi x7, x7, 1
    45 => x"F80002E3", -- 0xB4: beq x0, x0, for_1
    46 => x"00012503", -- 0xB8: lw a0, 0(sp)
    47 => x"00000063", -- 0xBC: beq x0, x0, fin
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
