library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity BancoPruebasUnidades is
    generic (modo : natural := 0);
end entity;

architecture pruebas of BancoPruebasUnidades is
    signal clk : std_logic := '0';
    signal reset : std_logic := '1';
    signal habilitar_pc : std_logic := '1';
    signal pc_in, pc_out, incremento, pc_sum : std_logic_vector(31 downto 0) := (others => '0');
    signal instr, desplazamiento, salto_inc : std_logic_vector(31 downto 0) := (others => '0');
    signal salto, sel5 : std_logic := '0';
    signal bajo : std_logic_vector(4 downto 0);
    signal imm12 : std_logic_vector(11 downto 0);
    signal imm32 : std_logic_vector(31 downto 0);
    signal direccion, fib, col : std_logic_vector(31 downto 0) := (others => '0');
    signal direccion_f, direccion_c : std_logic_vector(31 downto 0);
    signal opcode : std_logic_vector(6 downto 0) := "1100011";
    signal funct3 : std_logic_vector(2 downto 0) := "000";
    signal funct7 : std_logic_vector(6 downto 0) := "0000000";
    signal op : std_logic_vector(3 downto 0);
    signal we, alu_src, alu2reg, wem, mem_rd, imm_rd, branch, br_neg, usa_rs1, usa_rs2 : std_logic;
    signal a, b, resultado : std_logic_vector(31 downto 0) := (others => '0');
    signal md_we, md_re : std_logic := '0';
    signal md_f3 : std_logic_vector(2 downto 0) := "010";
    signal md_a, md_di, md_out, writeback : std_logic_vector(31 downto 0) := (others => '0');
    signal bank_ad, bank_a1 : std_logic_vector(4 downto 0) := "00001";
    signal bank_out, bank_unused : std_logic_vector(31 downto 0);
    signal bank_we : std_logic := '0';
    type words is array(natural range <>) of std_logic_vector(31 downto 0);
    constant fibonacci : words := (x"00000513",x"00100593",x"01E00293",x"00000393",x"00000413",x"00400493",x"00A42023",x"00B50633",x"00B00533",x"00C005B3",x"00940433",x"00138393",x"FE53C4E3",x"00000063");
    constant collatz : words := (x"01B00513",x"00100293",x"00000413",x"00A42023",x"02550463",x"00157313",x"00030A63",x"00A505B3",x"00A58533",x"00150513",x"00000463",x"00155513",x"00440413",x"FC000CE3",x"00000063");
    function all_x(v : std_logic_vector) return boolean is
    begin
        for i in v'range loop
            if v(i) /= 'X' then return false; end if;
        end loop;
        return true;
    end;
begin
    pc: entity work.ContadorPrograma port map(clk=>clk,reset=>reset,habilitar=>habilitar_pc,pc_siguiente=>pc_in,pc_actual=>pc_out);
    sumador: entity work.SumadorPC port map(pc_actual=>pc_in,incremento=>incremento,pc_siguiente=>pc_sum);
    generador: entity work.GeneradorDesplazamientoSalto port map(instruccion=>instr,desplazamiento=>desplazamiento);
    mux_salto: entity work.SelectorIncrementoPC port map(desplazamiento=>desplazamiento,salto=>salto,incremento=>salto_inc);
    mux_bajo: entity work.SelectorInmediato port map(d0=>instr(24 downto 20),d1=>instr(11 downto 7),sel=>sel5,y=>bajo);
    concatena: entity work.ConcatenadorInmediato port map(bits_altos=>instr(31 downto 25),bits_bajos=>bajo,salida=>imm12);
    extiende: entity work.ExtensorSigno port map(entrada=>imm12,salida=>imm32);
    direccion_f <= direccion when modo < 5 else (others=>'0');
    direccion_c <= direccion when modo = 0 or modo >= 5 else (others=>'0');
    rom_f: entity work.MemoriaFibonacci port map(a=>direccion_f,instruccion=>fib);
    rom_c: entity work.MemoriaCollatz port map(a=>direccion_c,instruccion=>col);
    control: entity work.Control port map(opcode=>opcode,funct7=>funct7,funct3=>funct3,reset=>reset,operacion=>op,we=>we,alu_src=>alu_src,alu2reg=>alu2reg,wem=>wem,mem_rd=>mem_rd,imm_rd=>imm_rd,branch=>branch,br_neg=>br_neg,usa_rs1=>usa_rs1,usa_rs2=>usa_rs2);
    ALU: entity work.ALU port map(operando_a=>a,operando_b=>b,operacion=>op,resultado=>resultado);
    memoria: entity work.MemoriaDatos port map(clk=>clk,we=>md_we,re=>md_re,funct3=>md_f3,a=>md_a,di=>md_di,dato=>md_out);
    wb: entity work.Mux32 port map(d0=>md_out,d1=>resultado,sel=>alu2reg,y=>writeback);
    banco: entity work.BancoDeRegistros port map(clk=>clk,we=>bank_we,ad=>bank_ad,di=>writeback,a1=>bank_a1,a2=>"00000",do1=>bank_out,do2=>bank_unused);
    process
        variable encoded : std_logic_vector(31 downto 0);
        variable bits : unsigned(12 downto 0);
        variable take : std_logic;
        procedure tick is
        begin
            clk <= '0'; wait for 2 ns; clk <= '1'; wait for 2 ns; clk <= '0'; wait for 2 ns;
        end;
    begin
        wait for 2 ns;
        if modo /= 0 then
            if (modo-1) mod 4 = 0 then direccion <= x"00000002";
            elsif (modo-1) mod 4 = 1 then direccion <= x"00000400";
            elsif (modo-1) mod 4 = 2 then direccion <= x"80000000";
            elsif (modo-1) mod 4 = 3 then direccion <= x"FFFFFFFF";
            end if;
            wait for 2 ns;
            assert false report "ROM acepto direccion invalida" severity failure;
            wait;
        end if;
        assert pc_out=x"00000000" report "PC reset asincrono" severity failure;
        reset <= '0'; pc_in <= x"800000FC"; wait for 2 ns;
        assert pc_out=x"00000000" report "PC cambia sin flanco" severity failure;
        tick;
        assert pc_out=x"800000FC" report "PC debe registrar entrada completa sin sumar" severity failure;
        pc_in <= x"FFFFFFFC"; incremento <= x"00000008"; wait for 2 ns;
        assert pc_sum=x"00000004" report "SumadorPC wrap modular" severity failure;
        incremento <= x"FFFFFFFC"; pc_in <= x"00000010"; wait for 2 ns;
        assert pc_sum=x"0000000C" report "SumadorPC incremento negativo" severity failure;
        reset <= '1'; wait for 2 ns;
        assert pc_out=x"00000000" report "PC reset sin flanco" severity failure;
        reset <= '0';
        -- Exhaustively cover all 4096 aligned B displacements, independent bit packing.
        for offset in integer range -2048 to 2047 loop
            bits := unsigned(to_signed(offset*2,13));
            encoded := (others=>'0');
            encoded(31):=bits(12); encoded(7):=bits(11);
            encoded(30 downto 25):=std_logic_vector(bits(10 downto 5));
            encoded(11 downto 8):=std_logic_vector(bits(4 downto 1));
            instr<=encoded; salto<='1'; wait for 1 ns;
            assert desplazamiento=std_logic_vector(to_signed(offset*2,32)) report "B inmediato reordenado/extremo" severity failure;
            assert salto_inc=desplazamiento report "SelectorIncrementoPC rama" severity failure;
        end loop;
        salto<='0'; wait for 2 ns;
        assert salto_inc=x"00000004" report "SelectorIncrementoPC secuencial" severity failure;
        salto<='X'; wait for 2 ns;
        assert all_x(salto_inc) report "SelectorIncrementoPC selector X" severity failure;
        instr<=x"ABCDE123"; sel5<='0'; wait for 2 ns;
        assert bajo=instr(24 downto 20) report "SelectorInmediato I" severity failure;
        sel5<='1'; wait for 2 ns;
        assert bajo=instr(11 downto 7) report "SelectorInmediato S" severity failure;
        sel5<='X'; wait for 2 ns;
        assert all_x(bajo) report "SelectorInmediato selector X" severity failure;
        for immediate in integer range -2048 to 2047 loop
            bits:=unsigned(to_signed(immediate,13));
            encoded:=(others=>'0');
            encoded(31 downto 20):=std_logic_vector(bits(11 downto 0));
            instr<=encoded; sel5<='0'; wait for 1 ns;
            assert imm32=std_logic_vector(to_signed(immediate,32)) report "I sign extension" severity failure;
            encoded(31 downto 25):=std_logic_vector(bits(11 downto 5));
            encoded(11 downto 7):=std_logic_vector(bits(4 downto 0));
            instr<=encoded; sel5<='1'; wait for 1 ns;
            assert imm32=std_logic_vector(to_signed(immediate,32)) report "S sign extension" severity failure;
        end loop;
        for word in 0 to 255 loop
            direccion<=std_logic_vector(to_unsigned(word*4,32)); wait for 1 ns;
            if word<fibonacci'length then
                assert fib=fibonacci(word) report "ROM Fibonacci palabra" severity failure;
            else assert fib=x"00000013" report "ROM Fibonacci NOP" severity failure;
            end if;
            if word<collatz'length then
                assert col=collatz(word) report "ROM Collatz palabra" severity failure;
            else assert col=x"00000013" report "ROM Collatz NOP" severity failure;
            end if;
        end loop;
        direccion<=(others=>'X'); wait for 2 ns;
        assert all_x(fib) and all_x(col) report "ROM direccion meta produce X" severity failure;
        direccion<=x"00000000";
        -- Both outcomes for six branch kinds through real Control+ALU ports.
        opcode<="1100011";
        for kind in 0 to 7 loop
            if kind/=2 and kind/=3 then
                funct3<=std_logic_vector(to_unsigned(kind,3));
                for outcome in 0 to 1 loop
                    if kind=0 or kind=1 then
                        a<=x"00000001";
                        if outcome=0 then b<=x"00000001"; else b<=x"00000002"; end if;
                    else
                        if outcome=0 then a<=x"FFFFFFFF"; b<=x"00000001";
                        else a<=x"00000001"; b<=x"FFFFFFFF"; end if;
                    end if;
                    wait for 2 ns;
                    take:=resultado(0) xor br_neg;
                    if kind=0 or kind=4 or kind=7 then
                        if outcome=0 then assert take='1' report "Rama tomada" severity failure;
                        else assert take='0' report "Rama no tomada" severity failure; end if;
                    else
                        if outcome=0 then assert take='0' report "Rama no tomada inversa" severity failure;
                        else assert take='1' report "Rama tomada inversa" severity failure; end if;
                    end if;
                    assert branch='1' and we='0' and wem='0' and alu_src='1' report "Control rama" severity failure;
                end loop;
            end if;
        end loop;
        opcode<="0100011"; funct3<="010"; wait for 2 ns;
        assert wem='1' and we='0' and imm_rd='1' and alu_src='0' report "Control store S" severity failure;
        md_a<=x"00000010"; md_di<=x"80FF7F01"; md_we<='1'; tick; md_we<='0';
        opcode<="0000011"; funct3<="010"; md_re<='1'; wait for 2 ns;
        assert we='1' and wem='0' and mem_rd='1' and alu2reg='0' and imm_rd='0' report "Control load I" severity failure;
        assert writeback=x"80FF7F01" report "Load mux writeback" severity failure;
        bank_we<='1'; tick; bank_we<='0'; wait for 1 ns;
        assert bank_out=x"80FF7F01" report "Load register writeback" severity failure;
        md_a<=x"00000013"; md_f3<="000"; wait for 2 ns;
        assert md_out=x"FFFFFF80" report "LB sign" severity failure;
        md_f3<="100"; wait for 2 ns;
        assert md_out=x"00000080" report "LBU zero" severity failure;
        md_a<=x"00000012"; md_f3<="001"; wait for 2 ns;
        assert md_out=x"FFFF80FF" report "LH sign" severity failure;
        md_f3<="101"; wait for 2 ns;
        assert md_out=x"000080FF" report "LHU zero" severity failure;
        opcode<="0010011"; funct3<="000"; a<=x"00000020"; b<=x"FFFFFFF0"; wait for 2 ns;
        assert writeback=x"00000010" and alu2reg='1' report "ALU writeback" severity failure;
        reset<='1'; wait for 2 ns;
        assert we='0' and wem='0' and mem_rd='0' and branch='0' report "Reset inhibits side effects" severity failure;
        report "UNIDADES OK" severity note;
        wait;
    end process;
end architecture;
