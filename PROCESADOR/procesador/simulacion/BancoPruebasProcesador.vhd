library ieee;
use ieee.std_logic_1164.all;

entity BancoPruebasProcesador is
    generic (programa : natural := 0; cambiar : boolean := false;
             reiniciar_en_vuelo : boolean := false);
end entity;

architecture pruebas of BancoPruebasProcesador is
    signal clk : std_logic := '0';
    signal reset : std_logic := '1';
    signal programa_sel : std_logic := '0';
begin
    uut: entity work.ProcesadorSegmentado(Estructural)
        port map(clk=>clk, reset=>reset, programa_sel=>programa_sel);
    clk <= not clk after 10 ns;
    process
    begin
        if programa=1 then programa_sel<='1'; end if;
        wait for 40 ns; reset<='0';
        if cambiar then
            wait for 40000 ns;
            reset<='1'; wait for 10 ns;
            programa_sel<=not programa_sel;
            wait for 30 ns; reset<='0';
        elsif reiniciar_en_vuelo then
            -- Tras C11: store comprometido, x2=3; la escritura de 99 sigue en vuelo.
            wait for 215 ns; reset<='1';
            wait for 40 ns; reset<='0';
        end if;
        wait;
    end process;
end architecture;
