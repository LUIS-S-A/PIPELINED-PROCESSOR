library ieee;
use ieee.std_logic_1164.all;

entity ContadorPrograma is
    port (
        clk, reset   : in  std_logic;
        habilitar    : in  std_logic;
        pc_siguiente : in  std_logic_vector(31 downto 0);
        pc_actual    : out std_logic_vector(31 downto 0)
    );
end entity ContadorPrograma;

architecture Secuencial of ContadorPrograma is
    signal cuenta : std_logic_vector(31 downto 0);
begin
    pc_actual <= cuenta;

    process(clk, reset)
    begin
        if reset = '1' then
            cuenta <= (others => '0');
        elsif rising_edge(clk) then
            if reset /= '0' then
                cuenta <= (others => 'X');
                assert false report "ContadorPrograma: reset indeterminado"
                    severity failure;
            elsif habilitar = '1' then
                -- En una pausa solo se retienen PC e IF/ID.
                cuenta <= pc_siguiente;
            end if;
        end if;
    end process;
end architecture Secuencial;
