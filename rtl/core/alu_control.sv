import riscv_pkg::*;

module alu_control(
    input logic[2:0] func3,
    input logic bit30,
    input logic[1:0] ALUOp,
    output alu_op_t aluControl
);

    always_comb begin
        case(ALUOp)
            ALUOP_LDST: begin
                aluControl = ALU_ADD;
            end

            ALUOP_BRANCH: begin
                aluControl = ALU_SUB;
            end

            ALUOP_RTYPE: begin
                case(func3)
                    3'b000: aluControl = (bit30==1'b0) ? ALU_ADD : ALU_SUB;
                    3'b111: aluControl = ALU_AND;
                    3'b110: aluControl = ALU_OR;
                    3'b001: aluControl = ALU_SLL;
                    3'b010: aluControl = ALU_SLT;
                    3'b011: aluControl = ALU_SLTU;
                    3'b100: aluControl = ALU_XOR;
                    3'b101: aluControl = (bit30==1'b0) ? ALU_SRL : ALU_SRA;
                    default: aluControl = ALU_ADD;
                endcase
            end

            ALUOP_ITYPE: begin
                case(func3)
                    3'b000: aluControl = ALU_ADD; // ADDI strictly ignores bit30!
                    3'b111: aluControl = ALU_AND;
                    3'b110: aluControl = ALU_OR;
                    3'b001: aluControl = ALU_SLL;
                    3'b010: aluControl = ALU_SLT;
                    3'b011: aluControl = ALU_SLTU;
                    3'b100: aluControl = ALU_XOR;
                    3'b101: aluControl = (bit30==1'b0) ? ALU_SRL : ALU_SRA;
                    default: aluControl = ALU_ADD;
                endcase
            end

            default: aluControl = ALU_ADD;
        endcase
    end

endmodule