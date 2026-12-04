library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
entity moduloMemoriaCollatz is port(a: in std_logic_vector(31 downto 0); instruccion: out std_logic_vector(31 downto 0)); end;
architecture ROM of moduloMemoriaCollatz is
type rom_t is array(0 to 255) of std_logic_vector(31 downto 0);
constant rom:rom_t := (
        0 => x"20002183",
        1 => x"FFF00093",
        2 => x"00100113",
        3 => x"00108463",
        4 => x"00100213",
        5 => x"00200213",
        6 => x"00208463",
        7 => x"00100213",
        8 => x"00200213",
        9 => x"00109463",
        10 => x"00100213",
        11 => x"00200213",
        12 => x"00209463",
        13 => x"00100213",
        14 => x"00200213",
        15 => x"0020C463",
        16 => x"00100213",
        17 => x"00200213",
        18 => x"00114463",
        19 => x"00100213",
        20 => x"00200213",
        21 => x"0020D463",
        22 => x"00100213",
        23 => x"00200213",
        24 => x"00115463",
        25 => x"00100213",
        26 => x"00200213",
        27 => x"0020E463",
        28 => x"00100213",
        29 => x"00200213",
        30 => x"00116463",
        31 => x"00100213",
        32 => x"00200213",
        33 => x"0020F463",
        34 => x"00100213",
        35 => x"00200213",
        36 => x"00117463",
        37 => x"00100213",
        38 => x"00200213",
        39 => x"20400293",
        40 => x"FE12AE23",
        41 => x"FFC28303",
        42 => x"FFC2C383",
        43 => x"FFC29403",
        44 => x"FFC2D483",
        45 => x"FFC2A503",
        46 => x"00000063",
        others=>x"00000013");
begin
process(a)
variable valid:boolean;
begin
valid:=true;
for i in a'range loop if a(i)/='0' and a(i)/='1' then valid:=false; end if; end loop;
instruccion<=(others=>'X');
if valid then
assert unsigned(a)<=1020 and a(1 downto 0)="00" report "fixture ROM address" severity failure;
if unsigned(a)<=1020 then instruccion<=rom(to_integer(unsigned(a(9 downto 2)))); end if;
end if;
end process;
end;
