library ieee;
use ieee.std_logic_1164.all;

entity BancoPruebasMemoriaPrograma is
    generic (modo : natural := 0);
end entity;

architecture pruebas of BancoPruebasMemoriaPrograma is
    signal direccion : std_logic_vector(31 downto 0) := (others => '0');
    signal instruccion : std_logic_vector(31 downto 0);
    signal fallo : std_logic_vector(1 downto 0);
begin
    memoria: entity work.MemoriaPrograma
        port map(a=>direccion, programa_sel=>'0', instruccion=>instruccion, fallo_busqueda=>fallo);
    process
    begin
        wait for 1 ns;
        case modo is
            when 0 =>
                assert instruccion=x"10000093" report "Primera instruccion externa" severity failure;
                direccion<=x"00000004"; wait for 1 ns;
                assert instruccion=x"02A00113" report "Segunda instruccion externa" severity failure;
                direccion<=x"00000008"; wait for 1 ns;
                assert instruccion=x"00000013" and fallo="00" report "Relleno NOP externo" severity failure;
            when 1 => direccion<=x"00000002"; wait for 1 ns;
                assert fallo="01" report "Codigo de fallo de alineacion incorrecto" severity failure;
                assert false report "MemoriaPrograma: direccion no alineada" severity failure;
            when 2 => direccion<=x"00001000"; wait for 1 ns;
                assert fallo="10" report "Codigo de fallo de rango incorrecto" severity failure;
                assert false report "MemoriaPrograma: direccion fuera de rango" severity failure;
            when 3 => direccion<=(others=>'X'); wait for 1 ns;
                assert instruccion=(instruccion'range=>'X') report "Fetch X" severity failure;
            when others => assert false report "Modo de prueba invalido" severity failure;
        end case;
        report "MEMORIA PROGRAMA OK" severity note;
        wait;
    end process;
end architecture;
