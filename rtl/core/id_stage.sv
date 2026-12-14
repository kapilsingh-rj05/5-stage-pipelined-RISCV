import pipeline_pkg::*;

module id_stage(
    input logic clk, reset,
    input if_id_t if_id_in,
    input logic[31:0] writeData,
    input logic[4:0] writeRegister,
    input logic RegWrite,
    input logic control_mux_sel,
    input logic stall_out,
    output logic is_branch,
    output logic[31:0] branch_target,
    output logic if_flush,
    output logic PCSrc,
    output id_ex_t id_ex_out
);

    logic[31:0] rv1, rv2, imm_val;
    logic ALUSrc, MemToReg, RegWrite_if, MemRead, MemWrite, Branch, ALUOp1, ALUOp0, jump;
    logic take_branch;
    logic mdu_enable;
    logic mvacc_en, clracc_en, mac_en;
    logic jalr_en, lui_en, auipc_en;

    regfile regfile(.rs1(if_id_in.instr[19:15]), .rs2(if_id_in.instr[24:20]), .clk(clk), .RegWrite(RegWrite), .rd(writeRegister), .writeData(writeData), .rv1(rv1), .rv2(rv2));
    imm_gen imm_gen(.instr(if_id_in.instr), .imm_val(imm_val));
    control ctrl(.opcode(if_id_in.instr[6:0]), .func7(if_id_in.instr[31:25]), .mdu_enable(mdu_enable), .ALUSrc(ALUSrc), .MemToReg(MemToReg), .RegWrite(RegWrite_if), .MemRead(MemRead), .MemWrite(MemWrite), .Branch(Branch), .ALUOp1(ALUOp1), .ALUOp0(ALUOp0), .jump(jump), .func3(if_id_in.instr[14:12]), .mac_en(mac_en), .mvacc_en(mvacc_en), .clracc_en(clracc_en), .lui_en(lui_en), .auipc_en(auipc_en), .jalr_en(jalr_en));

    always_comb begin
        if (Branch) begin
            case(if_id_in.instr[14:12])
                3'b000: take_branch = (rv1 == rv2);                     // BEQ
                3'b001: take_branch = (rv1 != rv2);                     // BNE
                3'b100: take_branch = ($signed(rv1) < $signed(rv2));    // BLT
                3'b101: take_branch = ($signed(rv1) >= $signed(rv2));   // BGE
                3'b110: take_branch = (rv1 < rv2);                      // BLTU
                3'b111: take_branch = (rv1 >= rv2);                     // BGEU
                default: take_branch = 1'b0;
            endcase
        end else begin
            take_branch = 1'b0;
        end
    end

    assign branch_target = jalr_en ? ((rv1 + imm_val) & ~32'd1) : if_id_in.pc + imm_val;
    assign id_ex_out.pc = if_id_in.pc;
    assign is_branch = Branch || jalr_en;
    assign if_flush = ((Branch && take_branch)||jump) && !stall_out;
    assign PCSrc = if_flush;
    assign id_ex_out.rv1 = rv1;
    assign id_ex_out.rv2 = rv2;
    assign id_ex_out.imm = imm_val;
    assign id_ex_out.rs1 = if_id_in.instr[19:15];
    assign id_ex_out.rs2 = if_id_in.instr[24:20];
    assign id_ex_out.rd = if_id_in.instr[11:7];
    assign id_ex_out.mdu_enable = control_mux_sel ? mdu_enable : 1'b0;
    assign id_ex_out.mvacc_en = control_mux_sel ? mvacc_en : 1'b0;
    assign id_ex_out.mac_en = control_mux_sel ? mac_en : 1'b0;
    assign id_ex_out.clracc_en = control_mux_sel ? clracc_en : 1'b0;
    assign id_ex_out.func3 = {if_id_in.instr[30], if_id_in.instr[14:12]};
    assign id_ex_out.control = control_mux_sel ? {ALUSrc, MemToReg, RegWrite_if, MemRead, MemWrite, Branch, ALUOp1, ALUOp0} : 8'd0; 
    assign id_ex_out.jump = control_mux_sel ? jump : 1'b0;
    assign id_ex_out.lui_en = control_mux_sel ? lui_en : 1'b0;
    assign id_ex_out.auipc_en = control_mux_sel ? auipc_en : 1'b0;


endmodule