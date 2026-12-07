library ieee;
use ieee.std_logic_1164.all;

entity RegistroIFID is
    port (
        clk, reset : in std_logic;
        habilitar : in std_logic;
        descartar : in std_logic;
        pc_entrada : in std_logic_vector(31 downto 0);
        instruccion_entrada : in std_logic_vector(31 downto 0);
        fallo_entrada : in std_logic_vector(1 downto 0);
        pc_salida : out std_logic_vector(31 downto 0);
        instruccion_salida : out std_logic_vector(31 downto 0);
        fallo_salida : out std_logic_vector(1 downto 0);
        valida_salida : out std_logic
    );
end entity;

architecture Secuencial of RegistroIFID is
begin
    process(clk, reset)
    begin
        if reset='1' then
            pc_salida <= (others=>'0');
            instruccion_salida <= (others=>'0');
            fallo_salida <= (others=>'0');
            valida_salida <= '0';
        elsif rising_edge(clk) then
            if descartar='1' then
            pc_salida <= (others=>'0');
            instruccion_salida <= (others=>'0');
            fallo_salida <= (others=>'0');
            valida_salida <= '0';
            elsif habilitar='1' then
                pc_salida <= pc_entrada;
                instruccion_salida <= instruccion_entrada;
                fallo_salida <= fallo_entrada;
                valida_salida <= '1';
            end if;
        end if;
    end process;
end architecture;

library ieee;
use ieee.std_logic_1164.all;

entity RegistroIDEX is
    port (
        clk, reset : in std_logic;
        burbuja : in std_logic;
        valida_entrada : in std_logic;
        fallo_entrada : in std_logic_vector(1 downto 0);
        pc_entrada : in std_logic_vector(31 downto 0);
        op1_entrada : in std_logic_vector(31 downto 0);
        op2_entrada : in std_logic_vector(31 downto 0);
        inmediato_entrada : in std_logic_vector(31 downto 0);
        desplazamiento_entrada : in std_logic_vector(31 downto 0);
        rs1_entrada : in std_logic_vector(4 downto 0);
        rs2_entrada : in std_logic_vector(4 downto 0);
        rd_entrada : in std_logic_vector(4 downto 0);
        funct3_entrada : in std_logic_vector(2 downto 0);
        operacion_entrada : in std_logic_vector(3 downto 0);
        we_entrada : in std_logic;
        alu_src_entrada : in std_logic;
        alu2reg_entrada : in std_logic;
        wem_entrada : in std_logic;
        mem_rd_entrada : in std_logic;
        branch_entrada : in std_logic;
        br_neg_entrada : in std_logic;
        valida_salida : out std_logic;
        fallo_salida : out std_logic_vector(1 downto 0);
        pc_salida : out std_logic_vector(31 downto 0);
        op1_salida : out std_logic_vector(31 downto 0);
        op2_salida : out std_logic_vector(31 downto 0);
        inmediato_salida : out std_logic_vector(31 downto 0);
        desplazamiento_salida : out std_logic_vector(31 downto 0);
        rs1_salida : out std_logic_vector(4 downto 0);
        rs2_salida : out std_logic_vector(4 downto 0);
        rd_salida : out std_logic_vector(4 downto 0);
        funct3_salida : out std_logic_vector(2 downto 0);
        operacion_salida : out std_logic_vector(3 downto 0);
        we_salida : out std_logic;
        alu_src_salida : out std_logic;
        alu2reg_salida : out std_logic;
        wem_salida : out std_logic;
        mem_rd_salida : out std_logic;
        branch_salida : out std_logic;
        br_neg_salida : out std_logic
    );
end entity;

architecture Secuencial of RegistroIDEX is
begin
    process(clk, reset)
    begin
        if reset='1' then
            valida_salida <= '0';
            fallo_salida <= (others=>'0');
            pc_salida <= (others=>'0');
            op1_salida <= (others=>'0');
            op2_salida <= (others=>'0');
            inmediato_salida <= (others=>'0');
            desplazamiento_salida <= (others=>'0');
            rs1_salida <= (others=>'0');
            rs2_salida <= (others=>'0');
            rd_salida <= (others=>'0');
            funct3_salida <= (others=>'0');
            operacion_salida <= (others=>'0');
            we_salida <= '0';
            alu_src_salida <= '0';
            alu2reg_salida <= '0';
            wem_salida <= '0';
            mem_rd_salida <= '0';
            branch_salida <= '0';
            br_neg_salida <= '0';
        elsif rising_edge(clk) then
            if burbuja='1' then
            valida_salida <= '0';
            fallo_salida <= (others=>'0');
            pc_salida <= (others=>'0');
            op1_salida <= (others=>'0');
            op2_salida <= (others=>'0');
            inmediato_salida <= (others=>'0');
            desplazamiento_salida <= (others=>'0');
            rs1_salida <= (others=>'0');
            rs2_salida <= (others=>'0');
            rd_salida <= (others=>'0');
            funct3_salida <= (others=>'0');
            operacion_salida <= (others=>'0');
            we_salida <= '0';
            alu_src_salida <= '0';
            alu2reg_salida <= '0';
            wem_salida <= '0';
            mem_rd_salida <= '0';
            branch_salida <= '0';
            br_neg_salida <= '0';
            else
                valida_salida <= valida_entrada;
                fallo_salida <= fallo_entrada;
                pc_salida <= pc_entrada;
                op1_salida <= op1_entrada;
                op2_salida <= op2_entrada;
                inmediato_salida <= inmediato_entrada;
                desplazamiento_salida <= desplazamiento_entrada;
                rs1_salida <= rs1_entrada;
                rs2_salida <= rs2_entrada;
                rd_salida <= rd_entrada;
                funct3_salida <= funct3_entrada;
                operacion_salida <= operacion_entrada;
                we_salida <= we_entrada;
                alu_src_salida <= alu_src_entrada;
                alu2reg_salida <= alu2reg_entrada;
                wem_salida <= wem_entrada;
                mem_rd_salida <= mem_rd_entrada;
                branch_salida <= branch_entrada;
                br_neg_salida <= br_neg_entrada;
            end if;
        end if;
    end process;
end architecture;

library ieee;
use ieee.std_logic_1164.all;

entity RegistroEXMEM is
    port (
        clk, reset : in std_logic;
        valida_entrada : in std_logic;
        resultado_entrada : in std_logic_vector(31 downto 0);
        dato_almacenar_entrada : in std_logic_vector(31 downto 0);
        rd_entrada : in std_logic_vector(4 downto 0);
        funct3_entrada : in std_logic_vector(2 downto 0);
        we_entrada : in std_logic;
        alu2reg_entrada : in std_logic;
        wem_entrada : in std_logic;
        mem_rd_entrada : in std_logic;
        valida_salida : out std_logic;
        resultado_salida : out std_logic_vector(31 downto 0);
        dato_almacenar_salida : out std_logic_vector(31 downto 0);
        rd_salida : out std_logic_vector(4 downto 0);
        funct3_salida : out std_logic_vector(2 downto 0);
        we_salida : out std_logic;
        alu2reg_salida : out std_logic;
        wem_salida : out std_logic;
        mem_rd_salida : out std_logic
    );
end entity;

architecture Secuencial of RegistroEXMEM is
begin
    process(clk, reset)
    begin
        if reset='1' then
            valida_salida <= '0';
            resultado_salida <= (others=>'0');
            dato_almacenar_salida <= (others=>'0');
            rd_salida <= (others=>'0');
            funct3_salida <= (others=>'0');
            we_salida <= '0';
            alu2reg_salida <= '0';
            wem_salida <= '0';
            mem_rd_salida <= '0';
        elsif rising_edge(clk) then
                valida_salida <= valida_entrada;
                resultado_salida <= resultado_entrada;
                dato_almacenar_salida <= dato_almacenar_entrada;
                rd_salida <= rd_entrada;
                funct3_salida <= funct3_entrada;
                we_salida <= we_entrada;
                alu2reg_salida <= alu2reg_entrada;
                wem_salida <= wem_entrada;
                mem_rd_salida <= mem_rd_entrada;
        end if;
    end process;
end architecture;

library ieee;
use ieee.std_logic_1164.all;

entity RegistroMEMWB is
    port (
        clk, reset : in std_logic;
        valida_entrada : in std_logic;
        resultado_entrada : in std_logic_vector(31 downto 0);
        dato_memoria_entrada : in std_logic_vector(31 downto 0);
        rd_entrada : in std_logic_vector(4 downto 0);
        we_entrada : in std_logic;
        alu2reg_entrada : in std_logic;
        valida_salida : out std_logic;
        resultado_salida : out std_logic_vector(31 downto 0);
        dato_memoria_salida : out std_logic_vector(31 downto 0);
        rd_salida : out std_logic_vector(4 downto 0);
        we_salida : out std_logic;
        alu2reg_salida : out std_logic
    );
end entity;

architecture Secuencial of RegistroMEMWB is
begin
    process(clk, reset)
    begin
        if reset='1' then
            valida_salida <= '0';
            resultado_salida <= (others=>'0');
            dato_memoria_salida <= (others=>'0');
            rd_salida <= (others=>'0');
            we_salida <= '0';
            alu2reg_salida <= '0';
        elsif rising_edge(clk) then
                valida_salida <= valida_entrada;
                resultado_salida <= resultado_entrada;
                dato_memoria_salida <= dato_memoria_entrada;
                rd_salida <= rd_entrada;
                we_salida <= we_entrada;
                alu2reg_salida <= alu2reg_entrada;
        end if;
    end process;
end architecture;
