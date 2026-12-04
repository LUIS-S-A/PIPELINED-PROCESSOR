library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
entity moduloMemoriaFibonacci is port(a: in std_logic_vector(31 downto 0); instruccion: out std_logic_vector(31 downto 0)); end;
architecture ROM of moduloMemoriaFibonacci is
type rom_t is array(0 to 255) of std_logic_vector(31 downto 0);
constant rom:rom_t := (
        0 => x"00000513",
        1 => x"00100593",
        2 => x"01E00293",
        3 => x"00000393",
        4 => x"00000413",
        5 => x"00400493",
        6 => x"00A42023",
        7 => x"00B50633",
        8 => x"00B00533",
        9 => x"00C005B3",
        10 => x"00940433",
        11 => x"00138393",
        12 => x"FE53C4E3",
        13 => x"00000013",
        14 => x"00002A03",
        15 => x"00402A03",
        16 => x"00802A03",
        17 => x"00C02A03",
        18 => x"01002A03",
        19 => x"01402A03",
        20 => x"01802A03",
        21 => x"01C02A03",
        22 => x"02002A03",
        23 => x"02402A03",
        24 => x"02802A03",
        25 => x"02C02A03",
        26 => x"03002A03",
        27 => x"03402A03",
        28 => x"03802A03",
        29 => x"03C02A03",
        30 => x"04002A03",
        31 => x"04402A03",
        32 => x"04802A03",
        33 => x"04C02A03",
        34 => x"05002A03",
        35 => x"05402A03",
        36 => x"05802A03",
        37 => x"05C02A03",
        38 => x"06002A03",
        39 => x"06402A03",
        40 => x"06802A03",
        41 => x"06C02A03",
        42 => x"07002A03",
        43 => x"07402A03",
        44 => x"00000063",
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
