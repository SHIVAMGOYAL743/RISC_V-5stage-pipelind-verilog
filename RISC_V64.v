module risc_v64(clk, reset);

    input clk, reset;

//    --------Defining Pipeline Registers--------

//  IF_ID register
reg [63:0] PC_IF_ID;
reg [31:0] INS_IF_ID;

// ID_EX register
reg RegWrite_ID_EX;              // WB Write Back Stage
reg MemToReg_ID_EX;              // WB Write Back Stage
reg MemRead_ID_EX;               // M  Memory Stage
reg MemWrite_ID_EX;              // M  Memory Stage
reg Branch_ID_EX;                // M  Memory Stage
reg ALUSrc_ID_EX;                // EX Execution Stage
reg [63:0]PC_ID_EX;              // Instruction address
reg [63:0]rs1_ID_EX;             // read data 1 value
reg [63:0]rs2_ID_EX;             // read data 2 value
reg [63:0]Imm_ID_EX;             // contain immediate sign extended value.
//reg funct7_30_ID_EX;           // contain funct7 second MSB
//reg [2:0] funct3_ID_EX;        // contain funct3
reg [2:0]ALU_controller_ID_EX;   // ALU control signal
reg [4:0] rd_ID_EX;              // contain destination register number

// EX_MEM register
reg RegWrite_EX_MEM;             // WB
reg MemToReg_EX_MEM;             // WB
reg MemRead_EX_MEM;              // M
reg MemWrite_EX_MEM;             // M
reg Branch_EX_MEM;               // M
reg [63:0]bradd_EX_MEM;
reg zero_EX_MEM;
reg [63:0]ALUresult_EX_MEM;
reg [63:0]rs2_EX_MEM;
reg [4:0]rd_EX_MEM;

// MEM_WB register
reg RegWrite_MEM_WB;              // WB
reg MemToReg_MEM_WB;              // WB
reg [63:0]readdata_MEM_WB;
reg [63:0]ALUresult_MEM_WB;
reg [4:0]rd_MEM_WB;

// Memorys
reg [31:0]ins_mem[0:1023];         //Instruction Memory
reg [63:0]data_mem[0:1023];        // Data Memory

// Register File..
reg [63:0]x[0:31];

// PC--> Instruction address
reg [63:0] PC;

// Control signals
reg PCSrc, RegWrite, MemToReg, MemRead, MemWrite, Branch, ALUSrc;

// Instruction Decode Varibles
reg [63:0]readdata1, readdata2, Imm_ID;  // ImmSel for selecting type of immediate value used....
reg [1:0]ALUOpID, ImmSelID;
reg [2:0]ALU_controllerID;               // Signal generated after ALUOpID generated
reg RegWriteID, MemToRegID, MemReadID, MemWriteID, BranchID, ALUSrcID;


// Execution stage Varibles
reg [63:0]branch_add_EX;
reg zeroEX;
reg [63:0]ALUresultEX;
reg [63:0]ALU_in2EX;

// Memory stage Varibles -- its control signal PCSrc defined in control signal
reg [63:0]readdataM;
// Write Back satge Varibles
reg [63:0]writedataWB;

//-------------------------------------------------------------------------------------------------

// Designing PC controller Triggered with Clock(clk)
always @(posedge clk)  
begin
    if(reset)
        begin
        PC <= 64'd0;
        PCSrc <= 1'b0;     // To initiate PC address

        PC_IF_ID  <= 64'd0;
        INS_IF_ID <= 32'd0;  
        //-----------------------------------------
        RegWrite_ID_EX          <=  1'b0;    
        MemToReg_ID_EX          <=  1'b0;    
        MemRead_ID_EX           <=  1'b0;    
        MemWrite_ID_EX          <=  1'b0;    
        Branch_ID_EX            <=  1'b0;    
        ALUSrc_ID_EX            <=  1'b0; 
        PC_ID_EX                <= 64'd0;
        rs1_ID_EX               <= 64'd0;
        rs2_ID_EX               <= 64'd0;
        Imm_ID_EX               <= 64'd0;
        ALU_controller_ID_EX    <= 3'b000;  
        rd_ID_EX                <= 5'd0;
        //-----------------------------------------
        RegWrite_EX_MEM         <=  1'b0;  
        MemToReg_EX_MEM         <=  1'b0;  
        MemRead_EX_MEM          <=  1'b0;  
        MemWrite_EX_MEM         <=  1'b0;  
        Branch_EX_MEM           <=  1'b0;  
        bradd_EX_MEM            <=  64'd0;
        zero_EX_MEM             <=  1'b0;
        ALUresult_EX_MEM        <=  64'd0;
        rs2_EX_MEM              <=  64'd0;
        rd_EX_MEM               <=  5'd0;
        //-------------------------------------------
        RegWrite_MEM_WB         <=  1'b0;
        MemToReg_MEM_WB         <=  1'b0;
        readdata_MEM_WB         <=  64'd0;
        ALUresult_MEM_WB        <=  64'd0;
        rd_MEM_WB               <=  5'd0;
        //-------------------------------------------
        x[0] <= 64'd0;          // X[0] contain zero 
        end
    else
        begin
        if(~PCSrc)
            PC <= PC + 1;
        else
            PC <= bradd_EX_MEM;
        end
    
end

//-------------------------------------------------------------------------------------------------

// IF_ID register assignment
always @(posedge clk)
begin
    PC_IF_ID <= PC;
    INS_IF_ID <= ins_mem[PC[9:0]];
end

//-------------------------------------------------------------------------------------------------

// Instruction decode Combinational circuit..
always @(*)
begin
    
    if(INS_IF_ID[6:0] == 7'b0110011)       // R-Type
        begin
            ALUOpID    = 2'b10;
            ImmSelID   = 2'b00; 
            RegWriteID = 1'b1;
            MemToRegID = 1'b0;
            MemWriteID = 1'b0;
            MemReadID  = 1'b0;
            BranchID   = 1'b0;
            ALUSrcID   = 1'b0;
        end
    else if (INS_IF_ID[6:0] == 7'b0000011)  // Load
        begin
            ALUOpID    = 2'b00;
            ImmSelID   = 2'b01; 
            RegWriteID = 1'b1;
            MemToRegID = 1'b1;
            MemWriteID = 1'b0;
            MemReadID  = 1'b1;
            BranchID   = 1'b0;
            ALUSrcID   = 1'b1;
        end
    else if (INS_IF_ID[6:0] == 7'b0010011)  // addi
        begin
            ALUOpID    = 2'b00;
            ImmSelID   = 2'b01; 
            RegWriteID = 1'b1;
            MemToRegID = 1'b0;
            MemWriteID = 1'b0;
            MemReadID  = 1'b0;
            BranchID   = 1'b0;
            ALUSrcID   = 1'b1;
        end
    else if (INS_IF_ID[6:0] == 7'b0100011)  // Store
        begin
            ALUOpID    = 2'b00;
            ImmSelID   = 2'b10; 
            RegWriteID = 1'b0;
            MemToRegID = 1'bx;
            MemWriteID = 1'b1;
            MemReadID  = 1'b0;
            BranchID   = 1'b0;
            ALUSrcID   = 1'b1;
        end
    else if (INS_IF_ID[6:0] == 7'b1100011)   // branch 1100011
        begin
            ALUOpID    = 2'b01;
            ImmSelID   = 2'b11; 
            RegWriteID = 1'b0;
            MemToRegID = 1'bx;
            MemWriteID = 1'b0;
            MemReadID  = 1'b0;
            BranchID   = 1'b1;
            ALUSrcID   = 1'b0;
        end
    else
        begin
            ALUOpID    = 2'b00;
            ImmSelID   = 2'b00;
            RegWriteID = 1'b0;
            MemToRegID = 1'b0;
            MemWriteID = 1'b0;
            MemReadID  = 1'b0;
            BranchID   = 1'b0;
            ALUSrcID   = 1'b0;
        end

    // ALU control unit
    if(ALUOpID == 2'b00)
        ALU_controllerID = 3'b000;      // add operation
    else if (ALUOpID == 2'b01)
        ALU_controllerID = 3'b001;      // branch_subtraction operation
    else if (ALUOpID == 2'b10)
    begin
        if(INS_IF_ID[14:12] == 3'b000)
        begin
            if(INS_IF_ID[30] == 1'b0)
                ALU_controllerID = 3'b000;
            else
                ALU_controllerID = 3'b001;
        end
        else if(INS_IF_ID[14:12] == 3'b111)
            ALU_controllerID = 3'b010;
        else if(INS_IF_ID[14:12] == 3'b110)
            ALU_controllerID = 3'b011;
        else if(INS_IF_ID[14:12] == 3'b100)
            ALU_controllerID = 3'b100;
        else if(INS_IF_ID[14:12] == 3'b101)
            ALU_controllerID = 3'b101;
        else
            ALU_controllerID = 3'bxxx;
    end
    else
        ALU_controllerID = 3'bxxx;
                     

    readdata1 = x[INS_IF_ID[19:15]];
    readdata2 = x[INS_IF_ID[24:20]];

    if(ImmSelID == 2'b00)
        Imm_ID = 64'd0;
    else if(ImmSelID == 2'b01)
        Imm_ID = {{52{INS_IF_ID[31]}}, INS_IF_ID[31:20]};
    else if(ImmSelID == 2'b10)
        Imm_ID = {{52{INS_IF_ID[31]}}, INS_IF_ID[31:25], INS_IF_ID[11:7]};
    else //ImmSelID--11
        Imm_ID = {{51{INS_IF_ID[31]}}, INS_IF_ID[31], INS_IF_ID[7],INS_IF_ID[30:25], INS_IF_ID[11:8],1'b0};
    
end

//-------------------------------------------------------------------------------------------------

// Till Decode Combinational
// ID_EX Register assignment
always @(posedge clk)
begin
    RegWrite_ID_EX         <= RegWriteID;   
    MemToReg_ID_EX         <= MemToRegID;
    MemRead_ID_EX          <= MemReadID;
    MemWrite_ID_EX         <= MemWriteID;
    Branch_ID_EX           <= BranchID;
    ALUSrc_ID_EX           <= ALUSrcID;
    PC_ID_EX               <= PC_IF_ID;
    rs1_ID_EX              <= readdata1;
    rs2_ID_EX              <= readdata2;
    Imm_ID_EX              <= Imm_ID;
    rd_ID_EX               <= INS_IF_ID[11:7];    // total 267 bits
    ALU_controller_ID_EX   <= ALU_controllerID; // 3 bit;
end

//-------------------------------------------------------------------------------------------------

// Execution stage combinational 

always @(*)
begin
    branch_add_EX = PC_ID_EX + Imm_ID_EX;
    if(~ALUSrc_ID_EX)
        ALU_in2EX = rs2_ID_EX;
    else
        ALU_in2EX = Imm_ID_EX;

    case(ALU_controller_ID_EX)
    3'b000 : begin
        ALUresultEX = rs1_ID_EX + ALU_in2EX;
        zeroEX = 1'b0;
        end
    3'b001 : begin
        ALUresultEX = rs1_ID_EX - ALU_in2EX;
        zeroEX = (rs1_ID_EX == ALU_in2EX);
        end
    3'b010 : begin
        ALUresultEX = rs1_ID_EX & ALU_in2EX;
        zeroEX = 1'b0;
        end
    3'b011 : begin
        ALUresultEX = rs1_ID_EX | ALU_in2EX;
        zeroEX = 1'b0;
        end
    3'b100 : begin
        ALUresultEX = rs1_ID_EX ^ ALU_in2EX;
        zeroEX = 1'b0;
        end        
    3'b101 : begin
        ALUresultEX = rs1_ID_EX >>> ALU_in2EX;
        zeroEX = 1'b0;
        end
    default : 
        begin
        ALUresultEX = 64'd0;
        zeroEX = 1'b0;
        end
    endcase

end

//-------------------------------------------------------------------------------------------------

// EX_MEM register assignment
always @(posedge clk)
begin
    RegWrite_EX_MEM   <= RegWrite_ID_EX;   
    MemToReg_EX_MEM   <= MemToReg_ID_EX;
    MemRead_EX_MEM    <= MemRead_ID_EX;
    MemWrite_EX_MEM   <= MemWrite_ID_EX;
    Branch_EX_MEM     <= Branch_ID_EX;
    bradd_EX_MEM      <= branch_add_EX;
    zero_EX_MEM       <= zeroEX;
    ALUresult_EX_MEM  <= ALUresultEX;
    rs2_EX_MEM        <= rs2_ID_EX;
    rd_EX_MEM         <= rd_ID_EX;
end

//-------------------------------------------------------------------------------------------------

// Memory combinational unit
always @(*)
begin

    readdataM = 64'd0;

    PCSrc = Branch_EX_MEM && zero_EX_MEM;

    if(MemWrite_EX_MEM)
        data_mem[ALUresult_EX_MEM[9:0]] = rs2_EX_MEM;

    if(MemRead_EX_MEM)
        readdataM = data_mem[ALUresult_EX_MEM[9:0]];
end

//-------------------------------------------------------------------------------------------------

// MEM_WB register assignment
always @(posedge clk)
begin
    RegWrite_MEM_WB   <= RegWrite_EX_MEM;   
    MemToReg_MEM_WB   <= MemToReg_EX_MEM;
    readdata_MEM_WB   <= readdataM;
    ALUresult_MEM_WB  <= ALUresult_EX_MEM;
    rd_MEM_WB         <= rd_EX_MEM;
end

//-------------------------------------------------------------------------------------------------

// Write back control unit
always @(*)
begin

    if(~MemToReg_MEM_WB)
        writedataWB = ALUresult_MEM_WB;
    else
        writedataWB = readdata_MEM_WB;

end

//-------------------------------------------------------------------------------------------------

always @(posedge clk)
begin
    if(RegWrite_MEM_WB && (rd_MEM_WB != 0))
        x[rd_MEM_WB] <= writedataWB;

    x[0] <= 64'd0;
end
endmodule
