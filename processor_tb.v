`timescale 1ns/1ps
module RISCprocessor_verify_tb;

//-------------------- SIGNAL DECLARATION --------------------//
reg Clk, Reset;
reg [7:0] InpExtWorld1, InpExtWorld2, InpExtWorld3, InpExtWorld4;
wire [7:0] OutExtWorld1, OutExtWorld2, OutExtWorld3, OutExtWorld4;

//-------------------- DUT INSTANTIATION --------------------//
RISCprocessor uut(Clk, Reset, InpExtWorld1, InpExtWorld2, InpExtWorld3, InpExtWorld4,
    OutExtWorld1, OutExtWorld2, OutExtWorld3, OutExtWorld4);

//-------------------- CLOCK GENERATION --------------------//
always #5 Clk = ~Clk;

//-------------------- TEST SEQUENCE --------------------//
initial begin
    $dumpfile("Wavedump.vcd");
    $dumpvars(0, RISCprocessor_verify_tb);

    Clk = 1'b0; Reset = 1'b1;
    InpExtWorld1 = 8'b00000000; InpExtWorld2 = 8'b00000000;
    InpExtWorld3 = 8'b00000000; InpExtWorld4 = 8'b00000000;

    //-------------------- RESET --------------------//
    @(posedge Clk); #1;
    @(posedge Clk); #1;
    Reset = 1'b0;

    //-------------------- RUN --------------------//
    repeat(70) @(posedge Clk);

    //-------------------- FINAL STATE --------------------//
    $display("");
    $display("================== REGISTER STATE ==================");
    $display("  R0=%08b   R1=%08b   R2=%08b   R3=%08b",
        uut.reg_compt_code_inst.reg_block[0].reg_inst.Dataout,
        uut.reg_compt_code_inst.reg_block[1].reg_inst.Dataout,
        uut.reg_compt_code_inst.reg_block[2].reg_inst.Dataout,
        uut.reg_compt_code_inst.reg_block[3].reg_inst.Dataout);
    $display("  R4=%08b   R5=%08b   R6=%08b   R7=%08b",
        uut.reg_compt_code_inst.reg_block[4].reg_inst.Dataout,
        uut.reg_compt_code_inst.reg_block[5].reg_inst.Dataout,
        uut.reg_compt_code_inst.reg_block[6].reg_inst.Dataout,
        uut.reg_compt_code_inst.reg_block[7].reg_inst.Dataout);
    $display("  R8=%08b   R9=%08b  R10=%08b  R11=%08b",
        uut.reg_compt_code_inst.reg_block[8].reg_inst.Dataout,
        uut.reg_compt_code_inst.reg_block[9].reg_inst.Dataout,
        uut.reg_compt_code_inst.reg_block[10].reg_inst.Dataout,
        uut.reg_compt_code_inst.reg_block[11].reg_inst.Dataout);
    $display(" R12=%08b  R13=%08b  R14=%08b  R15=%08b",
        uut.reg_compt_code_inst.reg_block[12].reg_inst.Dataout,
        uut.reg_compt_code_inst.reg_block[13].reg_inst.Dataout,
        uut.reg_compt_code_inst.reg_block[14].reg_inst.Dataout,
        uut.reg_compt_code_inst.reg_block[15].reg_inst.Dataout);
    $display("");
    $display("================== OUTPUT PORTS ==================");
    $display("  OutExtWorld1=%08b  OutExtWorld2=%08b",
        OutExtWorld1, OutExtWorld2);
    $display("  OutExtWorld3=%08b  OutExtWorld4=%08b",
        OutExtWorld3, OutExtWorld4);
    $display("==================================================");

    #20;
    $finish;
end

endmodule
