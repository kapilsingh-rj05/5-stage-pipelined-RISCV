package riscv_pkg;

    typedef enum logic[3:0] {
        ALU_AND=4'b0000,
        ALU_OR=4'b0001,
        ALU_ADD=4'b0010,
        ALU_SUB=4'b0110,
        ALU_XOR=4'b0011,
        ALU_SLL=4'b0100,
        ALU_SRL=4'b0101,
        ALU_SLT=4'b0111,
        ALU_SLTU=4'b1000,
        ALU_SRA=4'b1001
    } alu_op_t;

    typedef enum logic[1:0] {
        ALUOP_LDST=2'b00,
        ALUOP_BRANCH=2'b01,
        ALUOP_RTYPE=2'b10,
        ALUOP_ITYPE=2'b11
    } alu_opcode_t;

endpackage