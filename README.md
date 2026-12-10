# apb-peripheral-
Design and verification of an APB-based peripheral subsystem integrating GPIO and a programmable Timer using Verilog HDL.

# APB-Based Peripheral Subsystem

## Overview
A Verilog-based APB peripheral subsystem integrating an APB Master, GPIO Slave and Programmable Timer Slave.

## Architecture
- APB Master with IDLE, SETUP and ACCESS states.
- GPIO peripheral with data and direction registers.
- Programmable Timer with load, control, status and result registers.
- Address-based peripheral selection.
- Read-data and response multiplexing.

## APB Register Map

| Address | Register | Access |
|---------|----------|--------|
| 0x000 | GPIO_DATA | Read/Write |
| 0x004 | GPIO_DIR | Read/Write |
| 0x008 | GPIO_INPUT | Read |
| 0x100 | TIMER_LOAD | Read/Write |
| 0x104 | TIMER_CONTROL | Write |
| 0x108 | TIMER_STATUS | Read |
| 0x10C | TIMER_RESULT | Read |

## Verification
Verified using Verilog testbench and Vivado XSim.

- GPIO read/write operations
- Timer countdown and completion
- APB wait-state handling
- Invalid address detection
- Illegal register access detection
- Reset during countdown
- Timer result data integrity

## Tools
- Xilinx Vivado
  
## Repository Structure
- rtl/: RTL source files
- testbench/: Verification environment
- docs/: Architecture documentation
