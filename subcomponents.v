//============================================================//
//                     eightbitRegwithLoad                     //
//============================================================//
module eightbitRegwithLoad(
    input Clk,
    input Reset,
    input load,
    input [7:0] Datain,
    output reg [7:0] Dataout
);

always @(posedge Clk)
begin
    if (Reset)
        Dataout <= 8'b00000000;
    else if (load)
        Dataout <= Datain;
end

endmodule

//============================================================//
//                    Decoder4to16_withE                        //
//============================================================//
module Decoder4to16_withE(
    input [3:0] in,
    input enable,
    output reg [15:0] out
);

always @(*)
begin
    out = 16'b0000000000000000;
    if (enable)
        out[in] = 1'b1;
end

endmodule

//============================================================//
//                     MUX16to1_8bit                           //
//============================================================//
module MUX16to1_8bit(
    input [7:0] in0, in1, in2, in3, in4, in5, in6, in7,
    input [7:0] in8, in9, in10, in11, in12, in13, in14, in15,
    input [3:0] sel,
    output reg [7:0] out
);

always @(*)
begin
    case(sel)
        4'b0000: out = in0;
        4'b0001: out = in1;
        4'b0010: out = in2;
        4'b0011: out = in3;
        4'b0100: out = in4;
        4'b0101: out = in5;
        4'b0110: out = in6;
        4'b0111: out = in7;
        4'b1000: out = in8;
        4'b1001: out = in9;
        4'b1010: out = in10;
        4'b1011: out = in11;
        4'b1100: out = in12;
        4'b1101: out = in13;
        4'b1110: out = in14;
        4'b1111: out = in15;
    endcase
end

endmodule

//============================================================//
//                      MUX4to1_8bit                           //
//============================================================//
module MUX4to1_8bit(in0, in1, in2, in3, sel, out);

//-------------------- INPUT / OUTPUT --------------------//
input [7:0] in0, in1, in2, in3;
input [1:0] sel;
output reg [7:0] out;

//-------------------- COMBINATIONAL LOGIC --------------------//
always @(*) begin
    case(sel)
        2'b00: out = in0;
        2'b01: out = in1;
        2'b10: out = in2;
        2'b11: out = in3;
    endcase
end

endmodule

//============================================================//
//                      RegisterFile                           //
//============================================================//
module RegisterFile(
    input Clk,
    input Reset,
    input RegFileRead,
    input RegFileWrite,
    input [7:0] Datain,
    input [3:0] Source1, Source2, Source3, Destin,
    output [7:0] Dataout1, Dataout2, Dataout3
);

wire [15:0] load;
wire [7:0] R [15:0];

// Decoder
Decoder4to16_withE dec(
    .in(Destin),
    .enable(RegFileWrite),
    .out(load)
);

// 16 registers
genvar i;
generate
    for(i=0; i<16; i=i+1)
    begin: reg_block
        eightbitRegwithLoad reg_inst(
            .Clk(Clk),
            .Reset(Reset),
            .load(load[i]),
            .Datain(Datain),
            .Dataout(R[i])
        );
    end
endgenerate
wire [7:0] mux1_out, mux2_out, mux3_out;
// MUX for reading
MUX16to1_8bit mux1(
    R[0],R[1],R[2],R[3],R[4],R[5],R[6],R[7],
    R[8],R[9],R[10],R[11],R[12],R[13],R[14],R[15],
    Source1, mux1_out
);

MUX16to1_8bit mux2(
    R[0],R[1],R[2],R[3],R[4],R[5],R[6],R[7],
    R[8],R[9],R[10],R[11],R[12],R[13],R[14],R[15],
    Source2, mux2_out
);

MUX16to1_8bit mux3(
    R[0],R[1],R[2],R[3],R[4],R[5],R[6],R[7],
    R[8],R[9],R[10],R[11],R[12],R[13],R[14],R[15],
    Source3, mux3_out
);
// Output registers: latch MUX values on RegFileRead (T1),
// hold them stable for ALU (T2) and MEM (T3) stages.
reg [7:0] Dataout1_reg, Dataout2_reg, Dataout3_reg;

always @(posedge Clk) begin
    if (Reset) begin
        Dataout1_reg <= 8'b00000000;
        Dataout2_reg <= 8'b00000000;
        Dataout3_reg <= 8'b00000000;
    end
    else if (RegFileRead) begin
        Dataout1_reg <= mux1_out;
        Dataout2_reg <= mux2_out;
        Dataout3_reg <= mux3_out;
    end
end

assign Dataout1 = Dataout1_reg;
assign Dataout2 = Dataout2_reg;
assign Dataout3 = Dataout3_reg;

endmodule

//============================================================//
//                      InstMEM4096                            //
//============================================================//
module InstMEM4096(Clk, Reset, Address, InstRead, Dataout,
                   Opcode, Destin, Source1, Source2, Source3,
                   ADDR, ImmData, ADDR4);

//-------------------- INPUT / OUTPUT --------------------//
input Clk, Reset, InstRead;
input [11:0] Address;
output reg [31:0] Dataout;
output reg [7:0] Opcode, ImmData;
output reg [3:0] Destin, Source1, Source2, Source3, ADDR4;
output reg [11:0] ADDR;

//-------------------- MEMORY ARRAY --------------------//
reg [31:0] instmemory [0:4095];

//-------------------- INITIAL LOAD --------------------//
integer j;
initial begin
    for (j = 0; j < 4096; j = j + 1)
        instmemory[j] = 32'b0;
    $readmemb("program.txt", instmemory);
end

//-------------------- SEQUENTIAL READ + DECODE --------------------//
always @(posedge Clk) begin
    if (Reset) begin
        Dataout <= 0;
        Opcode <= 0; Destin <= 0; Source1 <= 0; Source2 <= 0; Source3 <= 0;
        ADDR <= 0; ImmData <= 0; ADDR4 <= 0;
    end
    else if (InstRead) begin
        Dataout <= instmemory[Address];

        // instruction decoding
        Opcode  <= instmemory[Address][31:24];
        Destin  <= instmemory[Address][23:20];
        Source1 <= instmemory[Address][19:16];
        Source2 <= instmemory[Address][15:12];
        Source3 <= instmemory[Address][3:0];

        ADDR    <= instmemory[Address][11:0];
        ImmData <= instmemory[Address][7:0];
        ADDR4   <= instmemory[Address][3:0];
    end
end

endmodule

//============================================================//
//                        SRAM256                              //
//============================================================//
module SRAM256(
    input Clk,
    input Reset,
    input [7:0] Address,
    input SRAMRead,
    input SRAMWrite,
    input [7:0] Datain,
    output reg [7:0] Dataout
);

reg [7:0] datamemsmall [0:255];

always @(posedge Clk) begin
    if (Reset) begin
        Dataout <= 0;
    end
    else begin
        if (SRAMRead)
            Dataout <= datamemsmall[Address];
        if (SRAMWrite)
            datamemsmall[Address] <= Datain;
    end
end

endmodule

//============================================================//
//                        SRAM4096                             //
//============================================================//
module SRAM4096(
    input Clk,
    input Reset,
    input [11:0] Address,
    input SRAMRead,
    input SRAMWrite,
    input [7:0] Datain,
    output reg [7:0] Dataout
);

reg [7:0] datamemlarge [0:4095];

always @(posedge Clk) begin
    if (Reset) begin
        Dataout <= 0;
    end
    else begin
        if (SRAMRead)
            Dataout <= datamemlarge[Address];
        if (SRAMWrite)
            datamemlarge[Address] <= Datain;
    end
end

endmodule

//============================================================//
//                       Stack256                              //
//============================================================//
module Stack256(Clk, Reset, StackRead, StackWrite, Datain, Dataout);

//-------------------- INPUT / OUTPUT --------------------//
input Clk, Reset, StackRead, StackWrite;
input [7:0] Datain;
output [7:0] Dataout;

//-------------------- STACK POINTER --------------------//
reg [7:0] SP;

//-------------------- SP ARITHMETIC --------------------//
wire [7:0] SP_plus1, SP_minus1;
assign SP_plus1  = SP + 8'b00000001;
assign SP_minus1 = SP - 8'b00000001;

//-------------------- ADDRESS MUX --------------------//
// sel = {0, StackRead}
wire [7:0] sram_addr;

MUX4to1_8bit mux4to1_8bit_addr(
    SP, SP_minus1,
    8'b00000000, 8'b00000000,
    {1'b0, StackRead},
    sram_addr
);

//-------------------- SP UPDATE MUX --------------------//
// sel = {StackRead, StackWrite}
wire [7:0] SP_next;

MUX4to1_8bit mux4to1_8bit_sp(
    SP, SP_plus1, SP_minus1, SP,
    {StackRead, StackWrite},
    SP_next
);

//-------------------- SP REGISTER --------------------//
always @(posedge Clk) begin
    if (Reset)
        SP <= 8'b00000000;
    else
        SP <= SP_next;
end

//-------------------- STACK MEMORY --------------------//
SRAM256 sram256_inst(Clk, Reset, sram_addr, StackRead, StackWrite, Datain, Dataout);

endmodule

//============================================================//
//                         ALU8                                //
//============================================================//
module ALU8(Clk, Reset, Operand1, Operand2, Opcode, ALUSave, ZflagSave, CflagSave, Zflag, Cflag, ALUout, ALUout2);

//-------------------- INPUT / OUTPUT --------------------//
input Clk, Reset, ALUSave, ZflagSave, CflagSave;
input [7:0] Operand1, Operand2, Opcode;
output reg Zflag, Cflag;
output reg [7:0] ALUout, ALUout2;

//-------------------- INTERNAL SIGNALS --------------------//
reg [8:0] temp;
reg [7:0] result;
reg carry, zero;
reg [15:0] mult_res;

//-------------------- COMBINATIONAL LOGIC --------------------//
always @(*) begin
    temp = 0; result = 0; carry = Cflag; zero = 0; mult_res = 0;

    case(Opcode)

        //---------- ADD GROUP ----------//
        8'b00000001, 8'b00000010: begin temp = Operand1 + Operand2; result = temp[7:0]; carry = temp[8]; end
        8'b00000011: begin temp = Operand1 + Operand2 + Cflag; result = temp[7:0]; carry = temp[8]; end

        //---------- SUB GROUP ----------//
        8'b00000100, 8'b00000101: begin temp = Operand1 + (~Operand2) + 1; result = temp[7:0]; carry = temp[8]; end
        8'b00000110: begin temp = Operand1 + (~Operand2) + Cflag; result = temp[7:0]; carry = temp[8]; end

        //---------- CMP ----------//
        8'b00000111, 8'b00001000: begin temp = Operand1 + (~Operand2) + 1; result = temp[7:0]; carry = temp[8]; end

        //---------- LOGICAL ----------//
        8'b00001001, 8'b00001010: result = Operand1 & Operand2;
        8'b00001011, 8'b00001100: result = Operand1 | Operand2;
        8'b00001101, 8'b00001110: result = Operand1 ^ Operand2;

        //---------- INC / DEC ----------//
        8'b00001111: begin temp = Operand1 + 8'b00000001; result = temp[7:0]; carry = Cflag; end
        8'b00010000: begin temp = Operand1 + (~8'b00000001) + 1; result = temp[7:0]; carry = Cflag; end

        //---------- MOVE ----------//
        8'b00010001: result = Operand2;
        8'b00010010: result = Operand1;
        8'b00010011: result = {Cflag, 6'b000000, Zflag};

        //---------- SHIFT ----------//
        8'b00011000: begin result = {1'b0, Operand1[7:1]}; carry = Operand1[0]; end
        8'b00011001: begin result = {Operand1[7], Operand1[7:1]}; carry = Operand1[0]; end
        8'b00011010: begin result = {Operand1[6:0], 1'b0}; carry = Operand1[7]; end

        //---------- ROTATE ----------//
        8'b00011011: begin result = {Operand1[0], Operand1[7:1]}; carry = Operand1[0]; end
        8'b00011100: begin result = {Operand1[6:0], Operand1[7]}; carry = Operand1[7]; end
        8'b00011101: begin result = {Cflag, Operand1[7:1]}; carry = Operand1[0]; end
        8'b00011110: begin result = {Operand1[6:0], Cflag}; carry = Operand1[7]; end

        //---------- MULTIPLY ----------//
        8'b00100111: begin mult_res = Operand1 * Operand2; result = mult_res[7:0]; end

        //---------- DEFAULT ----------//
        default: begin result = 8'b00000000; carry = Cflag; end

    endcase

    zero = (result == 8'b00000000);

end

//-------------------- SEQUENTIAL (REGISTER UPDATE) --------------------//
always @(posedge Clk) begin
    if (Reset) begin
        ALUout <= 0; ALUout2 <= 0; Zflag <= 0; Cflag <= 0;
    end
    else begin
        if (ALUSave) ALUout <= result;
        if (Opcode == 8'b00100111) ALUout2 <= mult_res[15:8];
        if (ZflagSave) Zflag <= zero;
        if (CflagSave) Cflag <= carry;
    end
end

endmodule

//============================================================//
//                       TimingGen                             //
//============================================================//
module TimingGen(
    input Clk, Reset,
    output reg T0,
    output reg T1,
    output reg T2,
    output reg T3,
    output reg T4
);

reg [2:0] state = 3'b000;

always @(posedge Clk)
begin
    if (Reset)
        state <= 3'b000;
    else
    begin
        if (state == 3'b100)
            state <= 3'b000;
        else
            state <= state + 3'b001;
    end
end

always @(*)
begin
    T0 = 0; T1 = 0; T2 = 0; T3 = 0; T4 = 0;

    case(state)
        3'b000: T0 = 1;
        3'b001: T1 = 1;
        3'b010: T2 = 1;
        3'b011: T3 = 1;
        3'b100: T4 = 1;
    endcase
end

endmodule

//============================================================//
//                      ProgCounter                            //
//============================================================//
module ProgCounter(
    input Clk,
    input Reset,
    input PCenable,
    input PCupdate,
    input [11:0] Address,
    output reg [11:0] PC
);

always @(posedge Clk)
begin
    if (Reset)
        PC <= 12'b000000000000;
    else
    begin
        if (PCupdate)
            PC <= Address;
        else if (PCenable)
            PC <= PC + 1;
    end
end

endmodule

//============================================================//
//                         INport                              //
//============================================================//
module INport(
    input Clk,
    input Reset,
    input INportRead,
    input [7:0] InpExtWorld1,
    input [7:0] InpExtWorld2,
    input [7:0] InpExtWorld3,
    input [7:0] InpExtWorld4,
    input [3:0] Address,
    output reg [7:0] Dataout
);

always @(posedge Clk)
begin
    if (Reset)
        Dataout <= 8'b00000000;
    else if (INportRead)
    begin
        case (Address)
            4'b0000: Dataout <= InpExtWorld1;
            4'b0001: Dataout <= InpExtWorld2;
            4'b0010: Dataout <= InpExtWorld3;
            4'b0011: Dataout <= InpExtWorld4;
            default: Dataout <= 8'b00000000;
        endcase
    end
end

endmodule

//============================================================//
//                        OUTport                              //
//============================================================//
module OUTport(
    input Clk,
    input Reset,
    input [3:0] Address,
    input [7:0] Datain,
    input OUTportWrite,
    output reg [7:0] OutExtWorld1,
    output reg [7:0] OutExtWorld2,
    output reg [7:0] OutExtWorld3,
    output reg [7:0] OutExtWorld4
);

always @(posedge Clk)
begin
    if (Reset)
    begin
        OutExtWorld1 <= 8'b00000000;
        OutExtWorld2 <= 8'b00000000;
        OutExtWorld3 <= 8'b00000000;
        OutExtWorld4 <= 8'b00000000;
    end
    else if (OUTportWrite)
    begin
        case (Address)
            4'b1000: OutExtWorld1 <= Datain;
            4'b1001: OutExtWorld2 <= Datain;
            4'b1010: OutExtWorld3 <= Datain;
            4'b1011: OutExtWorld4 <= Datain;
            default: ;
        endcase
    end
end

endmodule

//============================================================//
//                     ControlLogic                            //
//============================================================//
module ControlLogic(
    Clk, Reset, T1, T2, T3, T4, Zflag, Cflag, Opcode,
    PCupdate, SRAMRead, SRAMWrite, StackRead, StackWrite,
    ALUSave, ZflagSave, CflagSave, INportRead, OUTportWrite,
    RegFileRead, RegFileWrite
);

input Clk, Reset;
input T1, T2, T3, T4;
input Zflag, Cflag;
input [7:0] Opcode;

output reg PCupdate, SRAMRead, SRAMWrite, StackRead, StackWrite;
output reg ALUSave, ZflagSave, CflagSave;
output reg INportRead, OUTportWrite, RegFileRead, RegFileWrite;

always @(*) begin
    //---------------- DEFAULT ----------------//
    PCupdate = 0;
    SRAMRead = 0;
    SRAMWrite = 0;
    StackRead = 0;
    StackWrite = 0;
    ALUSave = 0;
    ZflagSave = 0;
    CflagSave = 0;
    INportRead = 0;
    OUTportWrite = 0;
    RegFileRead = 0;
    RegFileWrite = 0;

    //---------------- T1: REGISTER READ (1 cycle only) ----------------//
    // RegFileRead pulses for one cycle during T1 (decode phase).
    // The RegisterFile latches Source1/Source2/Source3 data into
    // output registers, which hold stable for ALU (T2), MEM (T3),
    // and write-back (T4) stages.
    if (T1 && Opcode != 8'b00000000) begin
        RegFileRead = 1;
    end

    //---------------- T2: EXECUTE ----------------//
    if (T2) begin
        case (Opcode)

            // ALU ops (C + Z)
            8'b00000001, 8'b00000010, 8'b00000011,
            8'b00000100, 8'b00000101, 8'b00000110:
                begin ALUSave = 1; ZflagSave = 1; CflagSave = 1; end

            // CMP
            8'b00000111, 8'b00001000:
                begin ZflagSave = 1; CflagSave = 1; end

            // Logical ops
            8'b00001001, 8'b00001010,
            8'b00001011, 8'b00001100,
            8'b00001101, 8'b00001110:
                begin ALUSave = 1; ZflagSave = 1; end

            // INC/DEC
            8'b00001111, 8'b00010000:
                begin ALUSave = 1; ZflagSave = 1; end

            // MOV
            8'b00010001, 8'b00010010, 8'b00010011:
                ALUSave = 1;

            // SHIFT / ROTATE
            8'b00011000, 8'b00011001, 8'b00011010,
            8'b00011011, 8'b00011100, 8'b00011101, 8'b00011110:
                begin ALUSave = 1; ZflagSave = 1; CflagSave = 1; end

            // MULT
            8'b00100111:
                ALUSave = 1;

        endcase
    end

    //---------------- T3: MEMORY / CONTROL ----------------//
    if (T3) begin
        case (Opcode)

            // LOAD
            8'b00010100, 8'b00010101: SRAMRead = 1;

            // STORE
            8'b00010110, 8'b00010111: SRAMWrite = 1;

            // JUMPS
            8'b00011111: PCupdate = Zflag;
            8'b00100000: PCupdate = ~Zflag;
            8'b00100001: PCupdate = Cflag;
            8'b00100010: PCupdate = ~Cflag;
            8'b00101010: PCupdate = 1;

            // STACK
            8'b00100011: begin StackWrite = 1; PCupdate = 1; end
            8'b00100100: StackRead = 1;
            8'b00100101: StackWrite = 1;
            8'b00100110: StackRead = 1;
            8'b00100111: StackWrite = 1;

            // IO
            8'b00101000: INportRead = 1;
            8'b00101001: OUTportWrite = 1;

        endcase
    end

    //---------------- T4: WRITE BACK ----------------//
    if (T4) begin
        case (Opcode)

            // Register write ops
            8'b00000001, 8'b00000010, 8'b00000011,
            8'b00000100, 8'b00000101, 8'b00000110,
            8'b00001001, 8'b00001010,
            8'b00001011, 8'b00001100,
            8'b00001101, 8'b00001110,
            8'b00001111, 8'b00010000,
            8'b00010001, 8'b00010010, 8'b00010011,
            8'b00010100, 8'b00010101,
            8'b00011000, 8'b00011001, 8'b00011010,
            8'b00011011, 8'b00011100,
            8'b00011101, 8'b00011110,
            8'b00100110, 8'b00100111,
            8'b00101000:
                RegFileWrite = 1;

            // RET updates PC
            8'b00100100: PCupdate = 1;

        endcase
    end
end

endmodule
