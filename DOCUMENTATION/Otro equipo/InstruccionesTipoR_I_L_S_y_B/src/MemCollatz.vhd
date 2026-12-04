library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

-- ROM RISC-V RV32I: Conjetura de Collatz (3n+1), n inicial = 27.
-- Puerto de direccion: 13 bits (direccion en bytes).
-- ROM fisica: 1 KB = 256 instrucciones de 32 bits.
-- Datos: 112 palabras (448 bytes) en memoria de datos.
entity MemCollatz is
    Port (
        direccion   : in  STD_LOGIC_VECTOR(12 downto 0);
        instruccion : out STD_LOGIC_VECTOR(31 downto 0)
    );
end MemCollatz;

architecture Behavioral of MemCollatz is
    type memoria_tipo is array (0 to 255) of STD_LOGIC_VECTOR(31 downto 0);
    constant ROM : memoria_tipo := (
         0 => x"01B00513", -- PC=000: addi x10,x0,27    ; valor inicial n
         1 => x"00100293", -- PC=004: addi x5,x0,1      ; condicion final n=1
         2 => x"00000413", -- PC=008: addi x8,x0,0      ; puntero memoria de datos
         3 => x"00A42023", -- PC=012: sw x10,0(x8)       ; guardar n
         4 => x"02550463", -- PC=016: beq x10,x5,fin     ; detener al llegar a 1
         5 => x"00157313", -- PC=020: andi x6,x10,1     ; obtener paridad
         6 => x"00030A63", -- PC=024: beq x6,x0,par     ; si es par, dividir entre 2
         7 => x"00A505B3", -- PC=028: add x11,x10,x10   ; x11 = 2*n
         8 => x"00A58533", -- PC=032: add x10,x11,x10   ; x10 = 3*n
         9 => x"00150513", -- PC=036: addi x10,x10,1    ; x10 = 3*n+1
        10 => x"00000463", -- PC=040: beq x0,x0,avanzar ; omitir rama par
        11 => x"00155513", -- PC=044: srli x10,x10,1    ; x10 = n/2
        12 => x"00440413", -- PC=048: addi x8,x8,4      ; siguiente palabra
        13 => x"FC000CE3", -- PC=052: beq x0,x0,ciclo   ; repetir
        14 => x"00000063", -- PC=056: beq x0,x0,fin     ; bucle final
        others => x"00000013" -- NOP
    );
begin
    -- Solo las direcciones 0..1023 pertenecen a esta ROM de 1 KB.
    -- Se ignoran los bits 1..0 por alineacion de instrucciones.
    process(direccion)
    begin
        if unsigned(direccion) < to_unsigned(1024, 13) then
            instruccion <= ROM(to_integer(unsigned(direccion(9 downto 2))));
        else
            instruccion <= x"00000013"; -- NOP fuera de rango
        end if;
    end process;
end Behavioral;
