-- Instantanea estructural portable del BDE; no regenerada nativamente por Active-HDL.
library ieee;
use ieee.std_logic_1164.all;

entity ProcesadorSegmentado is
    port(clk, reset, programa_sel : in std_logic);
end entity;

architecture Estructural of ProcesadorSegmentado is
    signal pc_if : std_logic_vector(31 downto 0);
    signal pc_siguiente : std_logic_vector(31 downto 0);
    signal instruccion_if : std_logic_vector(31 downto 0);
    signal pc_id : std_logic_vector(31 downto 0);
    signal instruccion_id : std_logic_vector(31 downto 0);
    signal op1_id : std_logic_vector(31 downto 0);
    signal op2_id : std_logic_vector(31 downto 0);
    signal inmediato_id : std_logic_vector(31 downto 0);
    signal desplazamiento_id : std_logic_vector(31 downto 0);
    signal inmediato_12_id : std_logic_vector(11 downto 0);
    signal inmediato_bajo_id : std_logic_vector(4 downto 0);
    signal valida_id : std_logic;
    signal habilitar_pc : std_logic;
    signal descartar : std_logic;
    signal burbuja_ex : std_logic;
    signal pausa : std_logic;
    signal salto_tomado : std_logic;
    signal escribir_registro : std_logic;
    signal escribir_memoria : std_logic;
    signal leer_memoria : std_logic;
    signal imm_rd_id : std_logic;
    signal usa_rs1_id : std_logic;
    signal usa_rs2_id : std_logic;
    signal valida_ex : std_logic;
    signal pc_ex : std_logic_vector(31 downto 0);
    signal op1_ex : std_logic_vector(31 downto 0);
    signal op2_ex : std_logic_vector(31 downto 0);
    signal inmediato_ex : std_logic_vector(31 downto 0);
    signal desplazamiento_ex : std_logic_vector(31 downto 0);
    signal rs1_ex : std_logic_vector(4 downto 0);
    signal rs2_ex : std_logic_vector(4 downto 0);
    signal rd_ex : std_logic_vector(4 downto 0);
    signal funct3_ex : std_logic_vector(2 downto 0);
    signal operacion_ex : std_logic_vector(3 downto 0);
    signal operacion_id : std_logic_vector(3 downto 0);
    signal we_ex : std_logic;
    signal we_id : std_logic;
    signal alu_src_ex : std_logic;
    signal alu_src_id : std_logic;
    signal alu2reg_ex : std_logic;
    signal alu2reg_id : std_logic;
    signal wem_ex : std_logic;
    signal wem_id : std_logic;
    signal mem_rd_ex : std_logic;
    signal mem_rd_id : std_logic;
    signal branch_ex : std_logic;
    signal branch_id : std_logic;
    signal br_neg_ex : std_logic;
    signal br_neg_id : std_logic;
    signal valida_mem : std_logic;
    signal resultado_mem : std_logic_vector(31 downto 0);
    signal dato_almacenar_mem : std_logic_vector(31 downto 0);
    signal rd_mem : std_logic_vector(4 downto 0);
    signal funct3_mem : std_logic_vector(2 downto 0);
    signal we_mem : std_logic;
    signal alu2reg_mem : std_logic;
    signal wem_mem : std_logic;
    signal mem_rd_mem : std_logic;
    signal valida_wb : std_logic;
    signal resultado_wb : std_logic_vector(31 downto 0);
    signal dato_memoria_wb : std_logic_vector(31 downto 0);
    signal rd_wb : std_logic_vector(4 downto 0);
    signal we_wb : std_logic;
    signal alu2reg_wb : std_logic;
    signal op1_reenviado : std_logic_vector(31 downto 0);
    signal op2_reenviado : std_logic_vector(31 downto 0);
    signal operando_b_ex : std_logic_vector(31 downto 0);
    signal dato_memoria_mem : std_logic_vector(31 downto 0);
    signal dato_escritura_wb : std_logic_vector(31 downto 0);
    signal fallo_if : std_logic_vector(1 downto 0);
    signal fallo_id : std_logic_vector(1 downto 0);
    signal fallo_ex : std_logic_vector(1 downto 0);
    signal resultado_ex : std_logic_vector(31 downto 0);
begin
    ContadorPC: entity work.ContadorPrograma
        port map(
            clk=>clk,
            reset=>reset,
            habilitar=>habilitar_pc,
            pc_siguiente=>pc_siguiente,
            pc_actual=>pc_if
        );
    MemoriaInstrucciones: entity work.MemoriaPrograma
        port map(
            a=>pc_if,
            programa_sel=>programa_sel,
            instruccion=>instruccion_if,
            fallo_busqueda=>fallo_if
        );
    RegistroIFID: entity work.RegistroIFID
        port map(
            clk=>clk,
            reset=>reset,
            habilitar=>habilitar_pc,
            descartar=>descartar,
            pc_entrada=>pc_if,
            instruccion_entrada=>instruccion_if,
            pc_salida=>pc_id,
            instruccion_salida=>instruccion_id,
            valida_salida=>valida_id,
            fallo_entrada=>fallo_if,
            fallo_salida=>fallo_id
        );
    BancoRegistros: entity work.BancoDeRegistros
        port map(
            clk=>clk,
            we=>escribir_registro,
            ad=>rd_wb,
            di=>dato_escritura_wb,
            a1=>instruccion_id(19 downto 15),
            do1=>op1_id,
            a2=>instruccion_id(24 downto 20),
            do2=>op2_id
        );
    Decodificacion: entity work.Control
        port map(
            opcode=>instruccion_id(6 downto 0),
            funct7=>instruccion_id(31 downto 25),
            funct3=>instruccion_id(14 downto 12),
            reset=>reset,
            operacion=>operacion_id,
            we=>we_id,
            alu_src=>alu_src_id,
            alu2reg=>alu2reg_id,
            wem=>wem_id,
            mem_rd=>mem_rd_id,
            imm_rd=>imm_rd_id,
            branch=>branch_id,
            br_neg=>br_neg_id,
            usa_rs1=>usa_rs1_id,
            usa_rs2=>usa_rs2_id
        );
    SelectorInmediato: entity work.SelectorInmediato
        port map(
            d0=>instruccion_id(24 downto 20),
            d1=>instruccion_id(11 downto 7),
            sel=>imm_rd_id,
            y=>inmediato_bajo_id
        );
    ConcatenadorInmediato: entity work.ConcatenadorInmediato
        port map(
            bits_altos=>instruccion_id(31 downto 25),
            bits_bajos=>inmediato_bajo_id,
            salida=>inmediato_12_id
        );
    ExtensorSigno: entity work.ExtensorSigno
        port map(
            entrada=>inmediato_12_id,
            salida=>inmediato_id
        );
    GeneradorDesplazamientoSalto: entity work.GeneradorDesplazamientoSalto
        port map(
            instruccion=>instruccion_id,
            desplazamiento=>desplazamiento_id
        );
    RegistroIDEX: entity work.RegistroIDEX
        port map(
            clk=>clk,
            reset=>reset,
            burbuja=>burbuja_ex,
            valida_entrada=>valida_id,
            valida_salida=>valida_ex,
            pc_entrada=>pc_id,
            pc_salida=>pc_ex,
            op1_entrada=>op1_id,
            op1_salida=>op1_ex,
            op2_entrada=>op2_id,
            op2_salida=>op2_ex,
            inmediato_entrada=>inmediato_id,
            inmediato_salida=>inmediato_ex,
            desplazamiento_entrada=>desplazamiento_id,
            desplazamiento_salida=>desplazamiento_ex,
            rs1_entrada=>instruccion_id(19 downto 15),
            rs1_salida=>rs1_ex,
            rs2_entrada=>instruccion_id(24 downto 20),
            rs2_salida=>rs2_ex,
            rd_entrada=>instruccion_id(11 downto 7),
            rd_salida=>rd_ex,
            funct3_entrada=>instruccion_id(14 downto 12),
            funct3_salida=>funct3_ex,
            operacion_entrada=>operacion_id,
            operacion_salida=>operacion_ex,
            we_entrada=>we_id,
            we_salida=>we_ex,
            alu_src_entrada=>alu_src_id,
            alu_src_salida=>alu_src_ex,
            alu2reg_entrada=>alu2reg_id,
            alu2reg_salida=>alu2reg_ex,
            wem_entrada=>wem_id,
            wem_salida=>wem_ex,
            mem_rd_entrada=>mem_rd_id,
            mem_rd_salida=>mem_rd_ex,
            branch_entrada=>branch_id,
            branch_salida=>branch_ex,
            br_neg_entrada=>br_neg_id,
            br_neg_salida=>br_neg_ex,
            fallo_entrada=>fallo_id,
            fallo_salida=>fallo_ex
        );
    Reenvio: entity work.UnidadReenvio
        port map(
            rs1_ex=>rs1_ex,
            rs2_ex=>rs2_ex,
            rd_mem=>rd_mem,
            rd_wb=>rd_wb,
            op1_ex=>op1_ex,
            op2_ex=>op2_ex,
            resultado_mem=>resultado_mem,
            dato_escritura_wb=>dato_escritura_wb,
            valida_mem=>valida_mem,
            we_mem=>we_mem,
            mem_rd_mem=>mem_rd_mem,
            valida_wb=>valida_wb,
            we_wb=>we_wb,
            op1_reenviado=>op1_reenviado,
            op2_reenviado=>op2_reenviado
        );
    Riesgos: entity work.DeteccionRiesgos
        port map(
            rs1_id=>instruccion_id(19 downto 15),
            rs2_id=>instruccion_id(24 downto 20),
            valida_id=>valida_id,
            usa_rs1_id=>usa_rs1_id,
            usa_rs2_id=>usa_rs2_id,
            valida_ex=>valida_ex,
            we_ex=>we_ex,
            mem_rd_ex=>mem_rd_ex,
            rd_ex=>rd_ex,
            pausa=>pausa
        );
    SelectorOperandoALU: entity work.Mux32
        port map(
            d0=>inmediato_ex,
            d1=>op2_reenviado,
            sel=>alu_src_ex,
            y=>operando_b_ex
        );
    UnidadALU: entity work.ALU
        port map(
            operando_a=>op1_reenviado,
            operando_b=>operando_b_ex,
            operacion=>operacion_ex,
            resultado=>resultado_ex
        );
    Flujo: entity work.ControlFlujo
        port map(
            comparacion_ex=>resultado_ex(0),
            pc_if=>pc_if,
            pc_ex=>pc_ex,
            desplazamiento_ex=>desplazamiento_ex,
            reset=>reset,
            pausa=>pausa,
            valida_ex=>valida_ex,
            branch_ex=>branch_ex,
            br_neg_ex=>br_neg_ex,
            valida_mem=>valida_mem,
            wem_mem=>wem_mem,
            mem_rd_mem=>mem_rd_mem,
            valida_wb=>valida_wb,
            we_wb=>we_wb,
            pc_siguiente=>pc_siguiente,
            salto_tomado=>salto_tomado,
            habilitar_pc=>habilitar_pc,
            descartar=>descartar,
            burbuja_ex=>burbuja_ex,
            escribir_registro=>escribir_registro,
            escribir_memoria=>escribir_memoria,
            leer_memoria=>leer_memoria,
            fallo_ex=>fallo_ex
        );
    RegistroEXMEM: entity work.RegistroEXMEM
        port map(
            clk=>clk,
            reset=>reset,
            valida_entrada=>valida_ex,
            valida_salida=>valida_mem,
            resultado_entrada=>resultado_ex,
            resultado_salida=>resultado_mem,
            dato_almacenar_entrada=>op2_reenviado,
            dato_almacenar_salida=>dato_almacenar_mem,
            rd_entrada=>rd_ex,
            rd_salida=>rd_mem,
            funct3_entrada=>funct3_ex,
            funct3_salida=>funct3_mem,
            we_entrada=>we_ex,
            we_salida=>we_mem,
            alu2reg_entrada=>alu2reg_ex,
            alu2reg_salida=>alu2reg_mem,
            wem_entrada=>wem_ex,
            wem_salida=>wem_mem,
            mem_rd_entrada=>mem_rd_ex,
            mem_rd_salida=>mem_rd_mem
        );
    MemoriaDatos: entity work.MemoriaDatos
        port map(
            clk=>clk,
            we=>escribir_memoria,
            re=>leer_memoria,
            funct3=>funct3_mem,
            a=>resultado_mem,
            di=>dato_almacenar_mem,
            dato=>dato_memoria_mem
        );
    RegistroMEMWB: entity work.RegistroMEMWB
        port map(
            clk=>clk,
            reset=>reset,
            valida_entrada=>valida_mem,
            valida_salida=>valida_wb,
            resultado_entrada=>resultado_mem,
            resultado_salida=>resultado_wb,
            dato_memoria_entrada=>dato_memoria_mem,
            dato_memoria_salida=>dato_memoria_wb,
            rd_entrada=>rd_mem,
            rd_salida=>rd_wb,
            we_entrada=>we_mem,
            we_salida=>we_wb,
            alu2reg_entrada=>alu2reg_mem,
            alu2reg_salida=>alu2reg_wb
        );
    SelectorEscrituraWB: entity work.Mux32
        port map(
            d0=>dato_memoria_wb,
            d1=>resultado_wb,
            sel=>alu2reg_wb,
            y=>dato_escritura_wb
        );
end architecture;
