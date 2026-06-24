# RV64 5-Stage Pipelined Processor

## Project Overview

This project implements a 64-bit RISC-V (RV64I) processor using Verilog HDL. The processor is designed using a classic 5-stage pipelined architecture and supports a subset of RISC-V instructions including arithmetic, logical, memory access, and branch operations.

The project demonstrates the complete datapath and control path of a pipelined processor and includes simulation testbenches for functional verification.

## Features

### Pipeline Architecture

The processor implements the following five pipeline stages:

1. **Instruction Fetch (IF)**
2. **Instruction Decode/Register Fetch (ID)**
3. **Execute (EX)**
4. **Memory Access (MEM)**
5. **Write Back (WB)**

Pipeline registers implemented:

* IF/ID
* ID/EX
* EX/MEM
* MEM/WB

### Supported Instructions

#### R-Type Instructions

* ADD
* SUB
* AND
* OR
* XOR
* SRA

#### I-Type Instructions

* ADDI
* LD

#### S-Type Instructions

* SD

#### B-Type Instructions

* BEQ

### Memory Organization

* Instruction Memory: 1024 × 32-bit
* Data Memory: 1024 × 64-bit
* Register File: 32 × 64-bit General Purpose Registers

## Simulation Environment

The design has been simulated using:

* Icarus Verilog (iverilog)
* GTKWave

## Running the Simulation

### Compile

```bash
iverilog -o output RISC_V64.v <testBench_name>.v
```

### Run Simulation

```bash
vvp output
```

### View Waveforms

```bash
gtkwave <file_name>.vcd
```

## Verification

The processor has been verified using dedicated testbenches covering:

* Arithmetic operations
* Logical operations
* Immediate instructions
* Load and Store instructions
* Branch instructions
* Pipeline register functionality

Example instructions tested:

```assembly
ADD
SUB
XOR
OR
AND
SRA
ADDI
LD
SD
BEQ
```

## Current Limitations


## How It Works

The processor follows a 5-stage pipelined architecture, allowing multiple instructions to be processed simultaneously at different stages of execution. Each clock cycle, instructions move through dedicated pipeline registers, improving throughput compared to a single-cycle implementation.

### Instruction Fetch (IF)

* The Program Counter (PC) provides the address of the next instruction.
* The instruction is fetched from Instruction Memory.
* The fetched instruction and PC value are stored in the IF/ID pipeline register.

### Instruction Decode (ID)

* The instruction opcode is decoded.
* Source register values are read from the Register File.
* Immediate values are extracted and sign-extended when required.
* Control signals for later stages are generated.
* Decoded information is stored in the ID/EX pipeline register.

### Execute (EX)

* The ALU performs arithmetic or logical operations.
* Branch target addresses are calculated.
* For branch instructions, register operands are compared.
* Results are stored in the EX/MEM pipeline register.

### Memory Access (MEM)

* Load (LD) instructions read data from Data Memory.
* Store (SD) instructions write data to Data Memory.
* Branch decisions are finalized.
* Results are passed to the MEM/WB pipeline register.

### Write Back (WB)

* The final result is written back to the destination register.
* Depending on the instruction, either:

  * ALU output is written back, or
  * Data loaded from memory is written back.

### Control Logic

The control unit generates signals such as:

* RegWrite
* MemRead
* MemWrite
* MemToReg
* Branch
* ALUSrc
* ALUControl

These signals determine the behavior of each pipeline stage for different instruction types.

### Pipeline Operation

Since forwarding and hazard detection are not yet implemented, data hazards are avoided by inserting NOP (No Operation) instructions between dependent instructions during testing.

This project demonstrates the complete datapath, control path, and pipeline register interactions of a basic RV64 pipelined processor.

* No forwarding unit implemented
* No hazard detection unit implemented
* NOP instructions are inserted manually between dependent instructions
* Only a subset of RV64I instructions is supported

##

### Design Optimization

In a conventional pipelined processor, the instruction is decoded in the ID stage, but ALU control generation is often deferred until the EX stage. This requires passing instruction-specific fields such as **funct3**, **funct7**, and **ALUOp** through the ID/EX pipeline register.

In this implementation, the complete **ALU control signal is generated during the Instruction Decode (ID) stage itself**. The generated ALU control code is then directly stored in the ID/EX pipeline register.

This approach provides the following advantages:

* Reduces the size of the ID/EX pipeline register.
* Eliminates the need to store **funct3** and **funct7** fields in the pipeline register.
* Eliminates the need to store the intermediate **ALUOp** control signal.
* Simplifies the Execute (EX) stage by providing a ready-to-use ALU control signal.
* Reduces hardware resources and control logic complexity.

As a result, the ID/EX register stores only the final ALU control code required by the Execute stage rather than storing instruction fields and generating the ALU control later.

