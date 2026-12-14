module ALU(
    input logic[3:0] aluControl,
    input logic[31:0] val1,
    input logic[31:0] val2,
    output logic zero,
    output logic[31:0] aluResult
);

    always_comb begin : alu
        case(aluControl)
            ALU_AND: aluResult = val1 & val2;
            ALU_OR: aluResult = val1 | val2;
            ALU_ADD: aluResult = val1 + val2;
            ALU_SUB: aluResult = val1 - val2;
            ALU_XOR: aluResult = val1 ^ val2;
            ALU_SLL: aluResult = val1 << val2[4:0];
            ALU_SRL: aluResult = val1 >> val2[4:0];
            ALU_SRA: aluResult = $signed(val1) >>> val2[4:0];
            ALU_SLT: aluResult = ($signed(val1) < $signed(val2)) ? 32'd1 : 32'd0;
            ALU_SLTU: aluResult = (val1 < val2) ? 32'd1 : 32'd0;
        default: aluResult = 32'b0;
        endcase
    end

    assign zero = (aluResult==32'b0);

endmodule