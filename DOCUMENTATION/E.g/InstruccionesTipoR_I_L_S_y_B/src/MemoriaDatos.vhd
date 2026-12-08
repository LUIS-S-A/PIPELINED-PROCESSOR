library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity MemoriaDatos is
    Port (
        clk       : in  STD_LOGIC;
        mem_read  : in  STD_LOGIC;
        mem_write : in  STD_LOGIC;
        direccion : in  STD_LOGIC_VECTOR(31 downto 0);
        di        : in  STD_LOGIC_VECTOR(31 downto 0);
        do        : out STD_LOGIC_VECTOR(31 downto 0)
    );
end MemoriaDatos;

architecture Behavioral of MemoriaDatos is

    -- 256 palabras de 32 bits = 1024 bytes
    type tipo_memoria is array (0 to 255) of STD_LOGIC_VECTOR(31 downto 0);
    signal memoria : tipo_memoria := (others => (others => '0'));

begin

    -- SW: guarda el dato en el flanco de subida
    process(clk)
    begin
        if rising_edge(clk) then
            if mem_write = '1' then
                -- Se usan direcciones de byte alineadas: 0, 4, 8, ...
                if unsigned(direccion) < 1024 and direccion(1 downto 0) = "00" then
                    memoria(to_integer(unsigned(direccion(9 downto 2)))) <= di;
                end if;
            end if;
        end if;
    end process;

    -- LW: lee una palabra sin esperar al reloj
    process(memoria, direccion, mem_read)
    begin
        do <= (others => '0');
        if mem_read = '1' then
            if unsigned(direccion) < 1024 and direccion(1 downto 0) = "00" then
                do <= memoria(to_integer(unsigned(direccion(9 downto 2))));
            end if;
        end if;
    end process;

end Behavioral;
