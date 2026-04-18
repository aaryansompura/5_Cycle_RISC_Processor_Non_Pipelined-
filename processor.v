module RISCprocessor(Clk, Reset, InpExtWorld1, InpExtWorld2, InpExtWorld3, InpExtWorld4,
    OutExtWorld1, OutExtWorld2, OutExtWorld3, OutExtWorld4);

//-------------------- INPUT / OUTPUT --------------------//
input Clk, Reset;
input [7:0] InpExtWorld1, InpExtWorld2, InpExtWorld3, InpExtWorld4;
output [7:0] OutExtWorld1, OutExtWorld2, OutExtWorld3, OutExtWorld4;

//-------------------- TIMING WIRES --------------------//
wire T0, T1, T2, T3, T4;

//-------------------- PROGRAM COUNTER WIRES --------------------//
wire [11:0] PC;
wire PCenable, PCupdate;

//-------------------- INSTRUCTION MEMORY WIRES --------------------//
wire [31:0] InstDataout;
wire [7:0] Opcode;
wire [3:0] Destin, Source1, Source2, Source3;
wire [11:0] ADDR;
wire [7:0] ImmData;
wire [3:0] ADDR4;

//-------------------- REGISTER FILE WIRES --------------------//
wire [7:0] RF_Dataout1, RF_Dataout2, RF_Dataout3;
wire RegFileRead, RegFileWrite;

//-------------------- ALU WIRES --------------------//
wire Zflag, Cflag;
wire [7:0] ALUout, ALUout2;
wire ALUSave, ZflagSave, CflagSave;

//-------------------- DATA MEMORY WIRES --------------------//
wire [7:0] SRAM_Dataout;
wire SRAMRead, SRAMWrite;

//-------------------- STACK WIRES --------------------//
wire [7:0] Stack_Dataout;
wire StackRead, StackWrite;

//-------------------- IO WIRES --------------------//
wire [7:0] INport_Dataout;
wire INportRead;
wire OUTportWrite;

//-------------------- XP POINTER --------------------//
wire [11:0] XP;
assign XP = {RF_Dataout1[3:0], RF_Dataout2[7:0]};

//-------------------- PC ENABLE --------------------//
assign PCenable = T0;

//-------------------- ALU OPERAND1 --------------------//
wire [7:0] ALU_Op1;
assign ALU_Op1 = RF_Dataout1;

//-------------------- ALU OPERAND2 MUX --------------------//
reg [7:0] ALU_Op2;
always @(*) begin
    case (Opcode)
        8'b00000010,   // ADDI
        8'b00000101,   // SUBI
        8'b00001000,   // CMPI
        8'b00001010,   // ANDI
        8'b00001100,   // ORI
        8'b00001110,   // EXORI
        8'b00010001:   // MOVI
            ALU_Op2 = ImmData;
        default:
            ALU_Op2 = RF_Dataout2;
    endcase
end

//-------------------- SRAM ADDRESS MUX --------------------//
reg [11:0] SRAM_Address;
always @(*) begin
    case (Opcode)
        8'b00010101,   // LOADI
        8'b00010111:   // STOREI
            SRAM_Address = XP;
        default:
            SRAM_Address = ADDR;
    endcase
end

//-------------------- SRAM DATAIN MUX --------------------//
reg [7:0] SRAM_Datain;
always @(*) begin
    case (Opcode)
        8'b00010111:   // STOREI uses Source3
            SRAM_Datain = RF_Dataout3;
        default:
            SRAM_Datain = RF_Dataout1;
    endcase
end

//-------------------- STACK DATAIN MUX --------------------//
reg [7:0] Stack_Datain;
always @(*) begin
    case (Opcode)
        8'b00100011:   // CALL: push return address
            Stack_Datain = PC[7:0];
        8'b00100111:   // UMULT: push high byte
            Stack_Datain = ALUout2;
        default:
            Stack_Datain = RF_Dataout1;
    endcase
end

//-------------------- PC ADDRESS MUX --------------------//
reg [11:0] PC_Address;
always @(*) begin
    case (Opcode)
        8'b00100100:   // RET: from stack
            PC_Address = {4'b0000, Stack_Dataout};
        default:
            PC_Address = ADDR;
    endcase
end

//-------------------- REGFILE DATAIN MUX --------------------//
reg [7:0] RF_Datain;
always @(*) begin
    case (Opcode)
        8'b00010100,   // LOAD
        8'b00010101:   // LOADI
            RF_Datain = SRAM_Dataout;
        8'b00100110:   // POP
            RF_Datain = Stack_Dataout;
        8'b00101000:   // IN
            RF_Datain = INport_Dataout;
        default:
            RF_Datain = ALUout;
    endcase
end

//-------------------- OUTPORT DATA --------------------//
wire [7:0] OUTport_Datain;
assign OUTport_Datain = RF_Dataout1;

//==================== MODULE INSTANTIATIONS ====================//

//-------------------- TIMING GENERATOR (time.v) --------------------//
TimingGen time_inst(
    Clk, Reset, T0, T1, T2, T3, T4
);

//-------------------- PROGRAM COUNTER (pc.v) --------------------//
ProgCounter pc_inst(
    Clk, Reset, PCenable, PCupdate, PC_Address, PC
);

//-------------------- INSTRUCTION MEMORY (instmem4096.v) --------------------//
InstMEM4096 instmem4096_inst(
    Clk, Reset, PC, T0, InstDataout,
    Opcode, Destin, Source1, Source2, Source3,
    ADDR, ImmData, ADDR4
);

//-------------------- REGISTER FILE (reg_compt_code.v) --------------------//
RegisterFile reg_compt_code_inst(
    Clk, Reset, RegFileRead, RegFileWrite, RF_Datain,
    Source1, Source2, Source3, Destin,
    RF_Dataout1, RF_Dataout2, RF_Dataout3
);

//-------------------- ALU (alu.v) --------------------//
ALU8 alu_inst(
    Clk, Reset, ALU_Op1, ALU_Op2, Opcode,
    ALUSave, ZflagSave, CflagSave,
    Zflag, Cflag, ALUout, ALUout2
);

//-------------------- DATA MEMORY (sram4096.v) --------------------//
SRAM4096 sram4096_inst(
    Clk, Reset, SRAM_Address, SRAMRead, SRAMWrite, SRAM_Datain, SRAM_Dataout
);

//-------------------- STACK (stack256.v) --------------------//
Stack256 stack256_inst(
    Clk, Reset, StackRead, StackWrite, Stack_Datain, Stack_Dataout
);

//-------------------- INPUT PORT (inport.v) --------------------//
INport inport_inst(
    Clk, Reset, INportRead,
    InpExtWorld1, InpExtWorld2, InpExtWorld3, InpExtWorld4,
    ADDR4, INport_Dataout
);

//-------------------- OUTPUT PORT (outport.v) --------------------//
OUTport outport_inst(
    Clk, Reset, ADDR4, OUTport_Datain, OUTportWrite,
    OutExtWorld1, OutExtWorld2, OutExtWorld3, OutExtWorld4
);

//-------------------- CONTROL LOGIC (controllogic.v) --------------------//
ControlLogic controllogic_inst(
    Clk, Reset, T1, T2, T3, T4, Zflag, Cflag, Opcode,
    PCupdate, SRAMRead, SRAMWrite, StackRead, StackWrite,
    ALUSave, ZflagSave, CflagSave, INportRead, OUTportWrite,
    RegFileRead, RegFileWrite
);

endmodule
