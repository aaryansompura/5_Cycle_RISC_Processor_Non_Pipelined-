# 5-Cycle Non-Pipelined RISC Processor

<p align="center">
  <img src="https://img.shields.io/badge/Course-CSE302_Computer_Organization_and_Architecture-blue" alt="Course CSE302">
  <img src="https://img.shields.io/badge/Language-Verilog_HDL-green" alt="Language">
</p>

## Overview
This repository contains the Verilog HDL implementation of a **5-cycle non-pipelined RISC processor**. It was developed as a group project for the CSE302 course. The processor features a custom 32-bit instruction set architecture and includes an 8-bit ALU, 16 general-purpose registers, stack memory, instruction/data SRAM, and support for I/O port operations.

## Architecture & Timing
The processor executes each instruction over a standard 5-cycle timing sequence (`T0` to `T4`):
1. **IF (Instruction Fetch) `T0`**: Increments PC and fetches the new instruction.
2. **ID (Instruction Decode) `T1`**: Reads operands from the Register File.
3. **EX (Execute) `T2`**: The ALU performs operations and computes condition flags (Z, C).
4. **MEM (Memory) `T3`**: Interacts with Data Memory (SRAM), Stack, or IN/OUT ports.
5. **WB (Write Back) `T4`**: Writes the result back into the Register File and updates the PC if applicable.

## Instruction Set Architecture (ISA)
Each instruction is exactly 32 bits wide, split as follows:
* **Opcode**: `[31:24]`
* **Destination (RD)**: `[23:20]`
* **Source-1 (RS1)**: `[19:16]`
* **Source-2 (RS2)**: `[15:12]`
* **Immediate (IMM)**: `[11:0]` (Used as a 12-bit main address, 8-bit immediate data, or 4-bit I/O address depending on the opcode)

### Supported Operations
The processor supports a rich set of instructions:
* **Arithmetic & Logic**: `ADD`, `ADDC`, `SUB`, `SUBC`, `INC`, `DEC`, `CMP`, `AND`, `OR`, `EXOR`, `unsignedMULT`
* **Immediate variants**: `ADDI`, `SUBI`, `CMPI`, `ANDI`, `ORI`, `EXORI`
* **Shifts & Rotates**: `LRS` (Logical), `ARS` (Arithmetic), `LLS`, `ROTR`, `ROTL`, `ROTRC`, `ROTLC`
* **Data Transfer**: `MOV`, `MOVI`, `MOVF` (Move Flags)
* **Memory & Stack**: `LOAD`, `LOADI`, `STORE`, `STOREI`, `PUSH`, `POP`
* **Control Flow**: Unconditional `JMP`, Conditional (`JMPZ`, `JMPNZ`, `JMPC`, `JMPNC`), `CALL`, `RET`
* **I/O Operations**: `IN`, `OUT`

## Hardware Components
The processor is built from structural interconnects encapsulating these key modules:
* `processor` (Top-level Structural Module)
* `ALU8`: 8-bit Arithmetic Logic Unit
* `RegisterFile`: Sixteen 8-bit registers (`R0`-`R15`)
* `InstMEM4096`: 4096x32-bit Instruction Memory storing program code
* `SRAM4096` / `SRAM256`: Data Memories
* `Stack256`: 8-bit Stack with hardware stack pointer
* `ProgCounter`: 12-bit Program Counter
* `TimingGen`: Cycle phase generator sequence
* `ControlLogic`: The control unit generating data-path signals for the stages
* `INport` / `OUTport`: Interfaces mapping to peripheral connections

## System Specifications
* **Data Bus**: 8-bit width for ALU and Register general registers.
* **Instruction Memory Address Bus**: 12-bits (allows up to 4096 program instructions).
* **Data Memory Address Bus**: 12-bits.
* **I/O Port Address Bus**: 4-bits (`0H`-`3H` for IN, `8H`-`BH` for OUT).

## Usage / Simulation
To compile and simulate the processor using **Icarus Verilog**:
1. Ensure your assembled machine code instructions are placed in `program.txt`.
2. Compile the design:
   ```bash
   iverilog -o sim.vvp processor_tb.v processor.v subcomponents.v
   ```
3. Run the simulation:
   ```bash
   vvp sim.vvp
   ```
*(A batch interface like `RunIcarus.bat` or `IcarusCommands.txt` can also be used if configured for your workspace).*
