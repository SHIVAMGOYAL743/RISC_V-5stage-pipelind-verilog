
`timescale 1ns/1ps

module tb_cpu;
    reg clk = 0, reset = 1;
    int errors = 0;

    risc_v64 dut (.clk(clk), .reset(reset));
    always #5 clk = ~clk;

  
    localparam [31:0] NOP = 32'h00000013;                       // addi x0,x0,0

    function [31:0] r_type(input [6:0] f7, input [4:0] rs2, rs1, input [2:0] f3, input [4:0] rd);
        r_type = {f7, rs2, rs1, f3, rd, 7'b0110011};
    endfunction
    function [31:0] add (input [4:0] rd, a, b); add  = r_type(7'b0000000, b, a, 3'b000, rd); endfunction
    function [31:0] sub (input [4:0] rd, a, b); sub  = r_type(7'b0100000, b, a, 3'b000, rd); endfunction
    function [31:0] and_(input [4:0] rd, a, b); and_ = r_type(7'b0000000, b, a, 3'b111, rd); endfunction
    function [31:0] or_ (input [4:0] rd, a, b); or_  = r_type(7'b0000000, b, a, 3'b110, rd); endfunction
    function [31:0] xor_(input [4:0] rd, a, b); xor_ = r_type(7'b0000000, b, a, 3'b100, rd); endfunction
    function [31:0] sra (input [4:0] rd, a, b); sra  = r_type(7'b0100000, b, a, 3'b101, rd); endfunction
    function [31:0] addi(input [4:0] rd, rs1, input integer imm);
        addi = {imm[11:0], rs1, 3'b000, rd, 7'b0010011};
    endfunction
    function [31:0] ld(input [4:0] rd, rs1, input integer off);
        ld = {off[11:0], rs1, 3'b011, rd, 7'b0000011};
    endfunction
    function [31:0] sd(input [4:0] rs2, rs1, input integer off);
        sd = {off[11:5], rs2, rs1, 3'b011, off[4:0], 7'b0100011};
    endfunction
    function [31:0] beq(input [4:0] rs1, rs2, input integer off);
        beq = {off[12], off[10:5], rs2, rs1, 3'b000, off[4:1], off[11], 7'b1100011};
    endfunction

    integer n;
    task put (input [31:0] i); begin dut.ins_mem[n] = i; n = n + 1; end endtask
    task nops(input integer k); integer j; begin for (j = 0; j < k; j = j + 1) put(NOP); end endtask

    task new_test;
        integer i;
        begin
            for (i = 0; i < 1024; i = i + 1) begin dut.ins_mem[i] = NOP; dut.data_mem[i] = 0; end
            for (i = 0; i < 32;   i = i + 1) dut.x[i] = 0;
            n = 0;
        end
    endtask

    task run(input integer cycles);
        begin
            reset = 1; repeat (2) @(negedge clk);
            reset = 0; repeat (cycles) @(negedge clk);
        end
    endtask

    task check_reg(input integer r, input [63:0] expv);
        if (dut.x[r] !== expv) begin
            errors = errors + 1;
            $display("  FAIL: x%0d = %0d (0x%h), expected %0d (0x%h)", r, dut.x[r], dut.x[r], expv, expv);
        end
    endtask
    task check_mem(input integer a, input [63:0] expv);
        if (dut.data_mem[a] !== expv) begin
            errors = errors + 1;
            $display("  FAIL: mem[%0d] = %0d, expected %0d", a, dut.data_mem[a], expv);
        end
    endtask

  
    initial begin
        // ---- Test 1: all R-type ops ----
        $display("Test 1: ADD SUB AND OR XOR SRA(positive)");
        new_test;
        dut.x[1] = 20; dut.x[2] = 10; dut.x[3] = 2;
        put(add (5,1,2));  put(sub (6,1,2));  put(xor_(7,1,2));
        put(or_ (8,1,2));  put(and_(9,1,2));  put(sra (10,1,3));
        run(40);
        check_reg(5, 30); check_reg(6, 10); check_reg(7, 30);
        check_reg(8, 30); check_reg(9, 0);  check_reg(10, 5);

        // ---- Test 2: ADDI (positive and negative immediate) ----
        $display("Test 2: ADDI");
        new_test;
        dut.x[1] = 20;
        put(addi(2,1,15));  put(addi(3,1,-5));
        run(30);
        check_reg(2, 35); check_reg(3, 15);

        // ---- Test 3: store then load ----
        $display("Test 3: SD / LD");
        new_test;
        dut.x[4] = 77; dut.x[20] = 100;
        put(sd(4,20,8));            // mem[108] = 77
        nops(3);
        put(ld(12,20,8));           // x12 = mem[108]
        run(40);
        check_mem(108, 77); check_reg(12, 77);

        // ---- Test 4: dependent instructions, 3 NOPs apart (no hazard logic needed) ----
        $display("Test 4: dependent chain with NOPs");
        new_test;
        dut.x[1] = 3;
        put(add(2,1,1)); nops(3);   // x2 = 6
        put(add(3,2,1)); nops(3);   // x3 = 9
        put(add(4,3,2));            // x4 = 15
        run(50);
        check_reg(2, 6); check_reg(3, 9); check_reg(4, 15);

        // ---- Test 5: x0 stays zero ----
        $display("Test 5: write to x0 is ignored");
        new_test;
        put(addi(0,0,5));
        run(30);
        check_reg(0, 0);

        // ---- Test 6: SRA with a NEGATIVE value must keep the sign ----
        $display("Test 6: SRA negative (arithmetic shift)");
        new_test;
        dut.x[1] = -64'sd8; dut.x[3] = 1;
        put(sra(10,1,3));
        run(30);
        check_reg(10, -64'sd4);

        // ---- Test 7: taken BEQ - the instruction right after it must not execute ----
        $display("Test 7: BEQ taken skips wrong-path instruction");
        new_test;
        dut.x[1] = 5; dut.x[2] = 5;
        put(beq(1,2,8));            // slot 0: taken, target = slot 2
        put(addi(7,0,99));          // slot 1: wrong path, must NOT run
        put(addi(8,0,1));           // slot 2: branch target
        run(40);
        check_reg(7, 0); check_reg(8, 1);

        $display("\n%s  (%0d errors)", errors == 0 ? "ALL TESTS PASSED" : "TESTS FAILED", errors);
        $finish;
    end
endmodule
