`timescale 1ns / 1ps

module top_tb();

    logic clock;
    logic reset;

    // Word indices from `nm` in sw/: (symbol_hex_addr - 32'h1000) >> 2
    localparam int FFT_N    = 16;
    localparam int DONE_IDX = 64;  // 0x1100: fft_done_flag
    localparam int RE_IDX   = 16;  // 0x1040: fft_re[0]
    localparam int IM_IDX   = 48;  // 0x10c0: fft_im[0]

    top dut (
        .clk(clock),
        .reset(reset)
    );

    // Clock Generation
    initial begin
        clock = 0;
        forever #5 clock = ~clock; // 10ns period
    end

    // Waveform Dump
    initial begin
        $dumpfile("wave.vcd");
        $dumpvars(0, top_tb);
    end

    // Cycle Counter & Auto-Stop on FFT Completion
    integer cycles;
    always @(posedge clock) begin
        if (!reset) begin
            cycles <= 0;
        end else begin
            cycles <= cycles + 1;

            if (dut.mem_stg.dMem.data_mem[DONE_IDX] == 32'hCAFEBABE) begin
                $display("\n========================================================");
                $display("   FFT FINISHED IN %0d CYCLES (N = %0d)", cycles, FFT_N);
                $display("========================================================");
                for (int k = 0; k < FFT_N; k++) begin
                    $display("Bin %2d: re = %6d, im = %6d",
                        k,
                        $signed(dut.mem_stg.dMem.data_mem[RE_IDX + k]),
                        $signed(dut.mem_stg.dMem.data_mem[IM_IDX + k]));
                end
                $display("========================================================\n");
                $finish;
            end
        end
    end

    // Reset & Timeout Failsafe
    initial begin
        reset = 0;
        #20;
        reset = 1;

        // Timeout failsafe (200,000 cycles at 10ns period)
        #2000000;
        $display("\n[TIMEOUT] fft_done_flag was never set to 0xCAFEBABE after %0d cycles.", cycles);
        $display("          Current PC = 0x%08h, fft_done_flag = 0x%08h\n",
            dut.pc_out, dut.mem_stg.dMem.data_mem[DONE_IDX]);
        $finish;
    end

endmodule