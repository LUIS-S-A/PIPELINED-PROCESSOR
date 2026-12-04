library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity ContadorPrograma is
    Port (
        clk          : in  STD_LOGIC;
        reset        : in  STD_LOGIC;
        pc_siguiente : in  STD_LOGIC_VECTOR(12 downto 0);
        pc_actual    : out STD_LOGIC_VECTOR(12 downto 0)
    );
end ContadorPrograma;

architecture Behavioral of ContadorPrograma is
    signal registro_pc : STD_LOGIC_VECTOR(12 downto 0);
begin
    -- Guarda la siguiente direccion en cada flanco de subida
    process(clk, reset)
    begin
        if reset = '1' then
            registro_pc <= (others => '0');
        elsif rising_edge(clk) then
            registro_pc <= pc_siguiente;
        end if;
    end process;

    pc_actual <= registro_pc;
end Behavioral;