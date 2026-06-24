module testBench1;
reg clk, reset;

risc_v64 R1(.clk(clk), .reset(reset));


initial clk = 1'b0;
always #5 clk = ~clk;


initial begin
    reset = 1'b1;
    #25 reset = 1'b0;
end


// Initialize Registers and Memory


initial 
begin
    // Registers
    R1.x[1]  = 64'd20;
    R1.x[2]  = 64'd10;
    R1.x[3]  = 64'd2;
    R1.x[4]  = 64'd7;

    // Base address register
    R1.x[20] = 64'd100;

    // Data memory
    R1.data_mem[108] = 64'd999;
end


// Program

initial 
begin
// ADD  x5 = x1+x2 = 30
R1.ins_mem[0] = 32'b00000000001000001000001010110011;

// SUB x6 = x1-x2 = 10
R1.ins_mem[1] = 32'b01000000001000001000001100110011;

// XOR x7 = x1^x2
R1.ins_mem[2] = 32'b00000000001000001100001110110011;

// OR x8 = x1|x2
R1.ins_mem[3] = 32'b00000000001000001110010000110011;

// AND x9 = x1&x2
R1.ins_mem[4] = 32'b00000000001000001111010010110011;

// SRA x10 = x1>>>x3
R1.ins_mem[5] = 32'b01000000001100001101010100110011;

// ADDI x11 = x1+15
R1.ins_mem[6] = 32'b00000000111100001000010110010011;

// SD MEM[108]=x4
R1.ins_mem[7] = 32'b00000000010010100011010000100011;

// LD x12=MEM[108]
R1.ins_mem[8] = 32'b00000000100010100000011000000011;

// BEQ x2,x2 (always taken)
R1.ins_mem[9] = 32'b00000000001000010000000101100011;

// skipped if branch works
R1.ins_mem[10] = 32'b00000000000000000000011010010011;

// target
R1.ins_mem[11] = 32'b00000000000100000000011010010011;
end

// Print Inputs
initial begin

    #1;

    $display(" INITIAL VALUES ");

    $display("x1  = %0d", R1.x[1]);
    $display("x2  = %0d", R1.x[2]);
    $display("x3  = %0d", R1.x[3]);
    $display("x4  = %0d", R1.x[4]);
    $display("x20 = %0d", R1.x[20]);

    $display("MEM[108] = %0d", R1.data_mem[108]);

end

// Print Outputs

initial begin

    #300;

    $display("FINAL VALUES");

    $display("ADD  x5  = %0d", R1.x[5]);
    $display("SUB  x6  = %0d", R1.x[6]);
    $display("XOR  x7  = %0d", R1.x[7]);
    $display("OR   x8  = %0d", R1.x[8]);
    $display("AND  x9  = %0d", R1.x[9]);
    $display("SRA  x10 = %0d", R1.x[10]);
    $display("ADDI x11 = %0d", R1.x[11]);
    $display("LD   x12 = %0d", R1.x[12]);
    $display("BEQ  x13 = %0d", R1.x[13]);
    $display("X0  x0 = %0d", R1.x[0]);

    $display("MEM[108] = %0d", R1.data_mem[108]);

end


initial begin
    $dumpfile("riscv1.vcd");
    $dumpvars(0,testBench1);

    #350 $finish;

end

endmodule