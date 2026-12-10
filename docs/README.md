# APB Peripheral Subsystem – Technical Documentation

## 1. Project Overview

This project implements an AMBA APB-based peripheral subsystem using Verilog HDL. It integrates an APB Master with two peripheral slaves:

- **GPIO (General Purpose Input/Output)**
- **Programmable Timer**

The subsystem demonstrates APB transaction handling, peripheral address decoding, register read/write operations, wait-state generation, error reporting, and timer control.

The design is modular, allowing individual peripherals to be developed and verified independently before integration.

## 2. System Architecture

The subsystem consists of four primary RTL modules:

| Module | Description |
|---|---|
| `apb_master` | Generates APB transactions and controls the transfer FSM. |
| `apb_gpio` | Implements GPIO data, direction, and input registers. |
| `apb_timer` | Implements a programmable countdown timer with status and result registers. |
| `apb_subsystem` | Integrates the master and peripheral slaves. |

### Data Flow

1. The external interface provides the address, write data, operation type, and transfer request.
2. The APB Master captures the request and initiates an APB transaction.
3. The address decoder selects either the GPIO or Timer peripheral.
4. The selected peripheral processes the transaction.
5. The peripheral returns read data, ready status, and error status.
6. The APB Master captures the response and provides the read data or error indication to the external interface.

## 3. APB Master Architecture

The APB Master uses a three-state finite state machine.

| State | Encoding | Function |
|---|---|---|
| IDLE | 00 | Waits for a transfer request. |
| SETUP | 01 | Initiates the APB setup phase. |
| ACCESS | 10 | Enables the APB access phase and waits for PREADY. |

### State Transitions

- IDLE → SETUP when `transfer = 1`.
- SETUP → ACCESS on the next clock cycle.
- ACCESS → IDLE when `PREADY = 1`.
- ACCESS remains active while `PREADY = 0`.

The master captures the read data when a read transaction completes. It also captures `PSLVERR` into `error_status`.

## 4. Peripheral Address Map

The subsystem uses a 9-bit address bus. Address bit 8 determines the selected peripheral.

| Address range | Peripheral |
|---|---|
| 0x000 – 0x0FF | GPIO |
| 0x100 – 0x1FF | Timer |

The implemented register addresses are:

### GPIO Register Map

| Address | Register | Access | Description |
|---|---|---|---|
| 0x000 | GPIO_DATA | Read/Write | Stores GPIO output data. |
| 0x004 | GPIO_DIR | Read/Write | Configures GPIO output direction. |
| 0x008 | GPIO_INPUT | Read-only | Reads external GPIO input signals. |

The GPIO output is generated using:

`GPIO_OUT = gpio_data_reg & gpio_dir_reg`

This ensures that only pins configured as outputs drive the corresponding output values.

### Timer Register Map

| Address | Register | Access | Description |
|---|---|---|---|
| 0x100 | TIMER_LOAD | Read/Write | Stores the timer's initial count value. |
| 0x104 | TIMER_CONTROL | Write-only | Starts the timer using bit 0. |
| 0x108 | TIMER_STATUS | Read-only | Reports timer busy and done status. |
| 0x10C | TIMER_RESULT | Read-only | Stores the original loaded timer value upon completion. |

**Timer status register format:**

| Bit | Description |
|---|---|
| Bit 0 | Timer busy |
| Bit 1 | Timer done |
| Bits 7:2 | Reserved; read as zero |

## 5. Programmable Timer Operation

The timer implements a countdown mechanism controlled through APB register accesses.

### Operating Sequence

1. Write the initial count value into `TIMER_LOAD`.
2. Write 1 to bit 0 of `TIMER_CONTROL` to start the timer.
3. The timer enters the COUNT state and begins decrementing.
4. `PREADY` remains low during the valid timer-start transaction while counting is in progress.
5. When the countdown completes, the timer enters the DONE state.
6. The timer updates its status and stores the original load value in `TIMER_RESULT`.
7. The APB transaction completes, and the timer returns to IDLE.

### Timer FSM

| State | Encoding | Description |
|---|---|---|
| IDLE | 00 | Waits for a valid start command. |
| COUNT | 01 | Decrements the timer counter. |
| DONE | 10 | Indicates countdown completion and waits for the APB transfer to complete. |

State sequence:

`IDLE → COUNT → DONE → IDLE`

## 6. Error Handling

The timer peripheral implements error detection for the following conditions:

- Access to an unmapped timer register address.
- Read access to the write-only `TIMER_CONTROL` register.
- Write access to the read-only `TIMER_STATUS` register.
- Write access to the read-only `TIMER_RESULT` register.
- Attempting to start the timer when `TIMER_LOAD` is zero.

The timer asserts `PSLVERR` when an invalid transaction completes.

The GPIO peripheral currently keeps `PSLVERR` deasserted.

## 7. Reset Operation

The design uses an active-low asynchronous reset signal, `PRESETn`.

When reset is asserted:

- The APB Master returns to IDLE.
- GPIO data and direction registers are cleared.
- Timer load, count, busy, done, and result registers are cleared.
- The timer FSM returns to IDLE.

## 8. Verification Strategy

The integrated subsystem is verified using a Verilog testbench in Xilinx Vivado XSim.

The testbench exercises the following operations:

| Test Case | Operation | Expected Behaviour |
|---|---|---|
| GPIO write | Write 0xA5 to GPIO_DATA | GPIO output updates according to direction. |
| GPIO direction | Write 0xFF to GPIO_DIR | All GPIO pins configured as outputs. |
| GPIO read | Read GPIO_DATA, GPIO_DIR and GPIO_INPUT | Correct register values returned. |
| Timer countdown | Load 3 and start timer | Counter decrements to zero. |
| Timer status | Read TIMER_STATUS | Done bit asserted and busy bit deasserted. |
| Timer result | Read TIMER_RESULT | Original load value returned. |
| Invalid address | Read 0x110 | Error status asserted. |
| Illegal read | Read TIMER_CONTROL | Error status asserted. |
| Illegal write | Write TIMER_STATUS or TIMER_RESULT | Error status asserted. |
| Data integrity | Attempt illegal TIMER_RESULT write | Stored timer result remains unchanged. |
| Reset | Assert reset during countdown | Timer count is cleared. |

## 9. Tools and Technologies

- Hardware Description Language: Verilog HDL
- Design and Simulation: Xilinx Vivado
- Simulator: Vivado XSim
- Verification: Verilog Testbench
- Version Control: Git and GitHub

## 10. Future Enhancements

Potential improvements include:

- Adding more APB-compatible peripherals.
- Implementing programmable timer interrupt generation.
- Extending GPIO functionality with configurable pin modes.
- Adding assertions and more comprehensive protocol verification.
- Performing synthesis and FPGA implementation.
- Measuring resource utilization and timing performance.

---

**Project:** APB Peripheral Subsystem  
**Architecture:** APB Master with GPIO and Programmable Timer Slaves  
**Language:** Verilog HDL
