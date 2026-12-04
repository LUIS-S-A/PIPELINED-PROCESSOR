library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

-- Memoria de instrucciones RISC-V RV32I.
-- Direccionamiento por byte: 13 bits (0..8191).
-- 2048 palabras de 32 bits, instrucciones alineadas a 4 bytes.
entity MemoriaPrograma is
    Port (
        direccion   : in  STD_LOGIC_VECTOR(12 downto 0);
        instruccion : out STD_LOGIC_VECTOR(31 downto 0)
    );
end MemoriaPrograma;

	architecture Behavioral of MemoriaPrograma is
    type tipo_memoria is array (0 to 2047) of STD_LOGIC_VECTOR(31 downto 0);

    -- Fibonacci: 10 terminos, almacenados en memoria de datos
    -- direcciones 0, 4, 8, ..., 36.
    -- x5=a, x6=b, x7=contador, x8=limite, x9=puntero, x10=temporal.
    constant programa : tipo_memoria := (
         0 => x"00000293", -- ADDI x5,  x0,  0       ; a=0
         1 => x"00100313", -- ADDI x6,  x0,  1       ; b=1
         2 => x"00000393", -- ADDI x7,  x0,  0       ; contador=0
         3 => x"00A00413", -- ADDI x8,  x0, 10       ; limite=10
         4 => x"00000493", -- ADDI x9,  x0,  0       ; puntero=0
         5 => x"0054A023", -- SW   x5, 0(x9)         ; guardar a
         6 => x"00628533", -- ADD  x10, x5, x6       ; siguiente=a+b
         7 => x"000302B3", -- ADD  x5, x6, x0        ; a=b
         8 => x"00050333", -- ADD  x6, x10, x0       ; b=siguiente
         9 => x"00448493", -- ADDI x9, x9, 4         ; puntero += 4
        10 => x"00138393", -- ADDI x7, x7, 1         ; contador += 1
        11 => x"FE83C4E3", -- BLT  x7, x8, -24       ; volver a SW
        12 => x"00000063", -- BEQ  x0, x0, 0         ; fin: bucle fijo
        others => x"00000013" -- NOP = ADDI x0, x0, 0
    );
begin
    -- Lectura combinacional. La direccion corresponde a bytes.
    -- Se descartan los 2 bits inferiores para indexar palabras.
    process(direccion)
    begin
        instruccion <= x"00000013";
        if direccion(1 downto 0) = "00" then
            instruccion <= programa(to_integer(unsigned(direccion(12 downto 2))));
        end if;
    end process;
end Behavioral;
