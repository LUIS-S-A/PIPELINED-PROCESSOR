library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity BancoDeRegistros is
    port (
        clk : in std_logic;
        we  : in std_logic;
        ad  : in std_logic_vector(4 downto 0);
        di  : in std_logic_vector(31 downto 0);
        a1  : in std_logic_vector(4 downto 0);
        do1 : out std_logic_vector(31 downto 0);
        a2  : in std_logic_vector(4 downto 0);
        do2 : out std_logic_vector(31 downto 0)
    );
end entity BancoDeRegistros;

architecture BancoDeRegistros of BancoDeRegistros is
    type reg_array is array (0 to 31) of std_logic_vector(31 downto 0);
    signal registers : reg_array;
    constant CONST_28 : std_logic_vector(31 downto 0) := x"DEADBEEF";
    constant CONST_29 : std_logic_vector(31 downto 0) := x"CAFEBABE";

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
    process(clk)
    begin
        if rising_edge(clk) then
            if we = '1' and binario(ad) and ad /= "00000" then
                registers(to_integer(unsigned(ad))) <= di;
            end if;
            registers(28) <= CONST_28;
            registers(29) <= CONST_29;
        end if;
    end process;

    do1 <= (others => '0') when a1 = "00000" else
           -- WB e ID comparten flanco; las constantes educativas nunca se puentean.
           di when we='1' and binario(ad) and ad=a1 and ad/="11100" and ad/="11101" else
           registers(to_integer(unsigned(a1))) when binario(a1) else
           (others => 'X');
    do2 <= (others => '0') when a2 = "00000" else
           di when we='1' and binario(ad) and ad=a2 and ad/="11100" and ad/="11101" else
           registers(to_integer(unsigned(a2))) when binario(a2) else
           (others => 'X');
end architecture BancoDeRegistros;
