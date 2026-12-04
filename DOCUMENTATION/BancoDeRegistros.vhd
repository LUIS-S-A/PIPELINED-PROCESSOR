library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity BancoDeRegistros is
    port (
        -- Entrada de Reloj
        clk          : in  std_logic;
        
        -- Puerto de Escritura Estándar (Write Port)
        we           : in  std_logic;                   -- Write Enable
        ad           : in  std_logic_vector(4 downto 0); -- Write Address (rd)
        di           : in  std_logic_vector(31 downto 0);-- Write Data
        
        -- Puerto de Lectura 1 (Read Port 1)
        a1           : in  std_logic_vector(4 downto 0); -- Read Address 1 (rs1)
        do1          : out std_logic_vector(31 downto 0);-- Read Data 1
        
        -- Puerto de Lectura 2 (Read Port 2)
        a2           : in  std_logic_vector(4 downto 0); -- Read Address 2 (rs2)
        do2          : out std_logic_vector(31 downto 0) -- Read Data 2
        
        -- ¡Puertos we_28/29 eliminados!
    );
end entity BancoDeRegistros;

architecture BancoDeRegistros of BancoDeRegistros is
    
    type REG_ARRAY is array (0 to 31) of std_logic_vector(31 downto 0);
    signal registers : REG_ARRAY;

    -- Definición de los valores constantes
    constant CONST_28 : std_logic_vector(31 downto 0) := x"DEADBEEF";
    constant CONST_29 : std_logic_vector(31 downto 0) := x"CAFEBABE";

begin
    
    -- Lógica de Escritura (Síncrona)
    process(clk)
    begin
        if rising_edge(clk) then
            
            -- 1. ESCRITURA ESTÁNDAR (Por instrucción)
            if we = '1' then
                -- REGLA RV32I: Ignorar escritura si la dirección es 0 (registro x0)
                if ad /= "00000" then
                    registers(to_integer(unsigned(ad))) <= di;
                end if;
            end if;

            -- 2. FUERZA CONSTANTE: Sobrescribir los registros 28 y 29 en cada ciclo.
            -- Esto garantiza que, incluso si una instrucción intenta escribir en estas
            -- direcciones, el valor constante se restaura inmediatamente.
            registers(28) <= CONST_28;
            registers(29) <= CONST_29;
            
        end if;
    end process;
    
    -- Lógica de Lectura 1 (Combinacional/Asíncrona)
    do1 <= (others => '0') when a1 = "00000" else
           registers(to_integer(unsigned(a1)));
                
    -- Lógica de Lectura 2 (Combinacional/Asíncrona)
    do2 <= (others => '0') when a2 = "00000" else
           registers(to_integer(unsigned(a2)));
                
end architecture BancoDeRegistros;