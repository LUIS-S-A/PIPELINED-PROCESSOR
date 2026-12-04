library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

-- ROM de instrucciones RISC-V RV32I
-- Genera 30 terminos F(0) a F(29) en memoria de datos.
-- Memoria de instrucciones: 1 KB = 256 palabras de 32 bits.
-- Direccion de entrada de 13 bits (se usan los 10 bits inferiores).
entity MemFibonacci30 is
    Port (
        direccion   : in  STD_LOGIC_VECTOR(12 downto 0);
        instruccion : out STD_LOGIC_VECTOR(31 downto 0)
    );
end MemFibonacci30;

architecture Behavioral of MemFibonacci30 is
    type memoria_tipo is array (0 to 255) of STD_LOGIC_VECTOR(31 downto 0);
    constant ROM : memoria_tipo := (
         0 => x"00000513", -- PC=000: addi x10,x0,0     ; F(0)
         1 => x"00100593", -- PC=004: addi x11,x0,1     ; F(1)
         2 => x"01E00293", -- PC=008: addi x5,x0,30     ; limite 30
         3 => x"00000393", -- PC=012: addi x7,x0,0      ; contador
         4 => x"00000413", -- PC=016: addi x8,x0,0      ; direccion datos
         5 => x"00400493", -- PC=020: addi x9,x0,4      ; 4 bytes por palabra
         6 => x"00A42023", -- PC=024: sw x10,0(x8)      ; guardar termino
         7 => x"00B50633", -- PC=028: add x12,x10,x11   ; siguiente termino
         8 => x"00B00533", -- PC=032: add x10,x0,x11    ; avanzar F(n)
         9 => x"00C005B3", -- PC=036: add x11,x0,x12    ; avanzar F(n+1)
        10 => x"00940433", -- PC=040: add x8,x8,x9      ; siguiente palabra
        11 => x"00138393", -- PC=044: addi x7,x7,1      ; contador++
        12 => x"FE53C4E3", -- PC=048: blt x7,x5,loop    ; repetir si contador < 30
        13 => x"00000063", -- PC=052: beq x0,x0,fin    ; detener PC
        others => x"00000013" -- NOP
    );
begin
    -- PC en bytes; cada instruccion ocupa cuatro bytes.
    instruccion <= ROM(to_integer(unsigned(direccion(9 downto 2))));
end Behavioral;
