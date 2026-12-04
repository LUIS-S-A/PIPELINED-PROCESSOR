library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
entity moduloMemoriaFibonacci is port(a: in std_logic_vector(31 downto 0); instruccion: out std_logic_vector(31 downto 0)); end;
architecture ROM of moduloMemoriaFibonacci is
type rom_t is array(0 to 255) of std_logic_vector(31 downto 0);
constant rom:rom_t := (
        0 => x"03900093",
        1 => x"20102023",
        2 => x"00000013",
        3 => x"00000063",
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
