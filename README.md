# AXI4-Lite Programmable PWM Peripheral IP Core

A Verilog RTL implementation of a memory-mapped, programmable PWM peripheral with an AXI4-Lite slave interface. The design supports fixed-duty and automatic breathing modes, configurable period and duty registers, sticky overflow status, and an interrupt output.

The repository contains the RTL design, an RTL-level testbench and waveform captures, plus a separate UVM-based verification environment.

## Features

### RTL design
- AXI4-Lite write-address, write-data, write-response, read-address and read-data channels
- Separate read and write finite-state machines
- Memory-mapped control, duty, status and period registers
- Byte-lane updates through `WSTRB`
- Fixed-duty PWM mode
- Automatic breathing mode with duty ramping
- Sticky overflow status with write-one-to-clear behavior
- `PWM_IRQ` output driven by the overflow status
- Self-checking RTL testbench

### Verification
- Existing RTL testbench for basic peripheral operation
- Separate UVM environment under [UVM verification environment](https://github.com/pallavibehurageek-cyber/AXI4-Lite-PWM-Peripheral-RTL-UVM-Verification/tree/axi-pwm-uvm-verification/UVM_Verification)
- UVM driver, monitor, sequencer, scoreboard and functional coverage
- Directed, constrained-random, concurrent read/write and RAL sequences
- SystemVerilog Assertions (SVA) checker

> **Verification status:** The UVM source environment has been added, but it has not yet been compiled or run in a UVM/SVA-capable simulator. Do not interpret the presence of the testbench, assertions or coverage model as a passing regression. See the [UVM verification README](https://github.com/pallavibehurageek-cyber/AXI4-Lite-PWM-Peripheral-RTL-UVM-Verification/blob/axi-pwm-uvm-verification/UVM_Verification/README.md) for run instructions and outstanding validation.

## Design overview

The peripheral accepts register accesses from an AXI4-Lite master. The register interface configures the PWM engine, which generates the output waveform and reports overflow through the status register and `PWM_IRQ`.

```text
AXI4-Lite Master
       |
       v
AXI4-Lite Slave Interface
       |
       +-------- Read FSM
       |
       +-------- Write FSM
       |
       v
Control / Duty / Period / Status Registers
       |
       v
PWM Engine
  +----+----+
  |         |
Fixed     Breathing
Mode        Mode
  |         |
  +----+----+
       |
       v
   PWM_OUT

Overflow Status ----> PWM_IRQ
```

## AXI4-Lite interface

| Channel | Purpose |
|---|---|
| AW | Write address |
| W | Write data and byte strobes |
| B | Write response |
| AR | Read address |
| R | Read data and read response |

The RTL contains separate read and write control paths. The UVM environment tests independent AW/W presentation timing and allows one read and one write transaction to be active concurrently. It does not claim support for multiple outstanding reads or multiple outstanding writes.

## Register map

| Address | Register | Fields | Description |
|---|---|---|---|
| `0x0` | CONTROL | bit 0: enable; bit 1: mode | Enables PWM and selects fixed or breathing mode |
| `0x4` | DUTY | bits [7:0] | Fixed-mode duty setting |
| `0x8` | STATUS | bit 0: enable state; bit 1: overflow | Status and sticky overflow indication |
| `0xC` | PERIOD | bits [15:0] | PWM period in clock cycles |

### Reset values

| Register | Reset value |
|---|---:|
| CONTROL | `0x00000000` |
| DUTY | `0x00000080` (128) |
| STATUS | `0x00000000` |
| PERIOD | `0x00000064` (100) |

### Register behavior

- **CONTROL (`0x0`):** bit 0 enables the PWM output. Bit 1 selects the operating mode: `0` for fixed duty and `1` for breathing mode. The implemented control fields are updated through byte lane 0.
- **DUTY (`0x4`):** bits [7:0] hold the fixed-mode duty setting. The implemented field is updated through byte lane 0.
- **STATUS (`0x8`):** bit 0 reflects the enable state; bit 1 is a sticky overflow flag. Writing a 1 to bit 1 through byte lane 0 clears the flag.
- **PERIOD (`0xC`):** bits [15:0] set the PWM period. Byte lanes 0 and 1 update the low and high bytes independently.

The RTL acknowledges unmapped accesses; unmapped reads return zero and unmapped writes do not update the defined registers.

## PWM operation

The PWM counter advances while the peripheral is enabled and wraps at the programmed period. In fixed mode, the programmed DUTY value determines the output threshold. In breathing mode, the duty value is automatically ramped to create a fade-in/fade-out effect.

The implemented output comparison uses the period and 8-bit duty value to calculate the active threshold. A DUTY value of zero produces no active interval; 255 is near full scale.

## Repository layout

```text
.
├── axi_pwm_peripheral.v
├── tb_axi_pwm_peripheral.v
├── pwm_transaction_waveforms.png
├── pwm_peripheral_simulation.png
├── UVM_Verification/
│   ├── axi_pwm_if.sv
│   ├── axi_pwm_uvm_pkg.sv
│   ├── axi_pwm_driver.svh
│   ├── axi_pwm_monitor.svh
│   ├── axi_pwm_scoreboard.svh
│   ├── axi_pwm_coverage.svh
│   ├── axi_pwm_sva_checker.sv
│   ├── ral/
│   ├── tests/
│   ├── docs/
│   ├── scripts/
│   ├── filelist.f
│   ├── Makefile
│   └── README.md
└── README.md
```

## Running the RTL testbench

The RTL-level testbench is `tb_axi_pwm_peripheral.v`. The waveform captures in the repository document example RTL simulation activity.

Tools previously used for the RTL simulation flow include:
- Icarus Verilog
- GTKWave

The UVM environment uses a separate Questa/ModelSim flow and is documented independently. The RTL-only simulator flow should not be confused with UVM/SVA validation.

## UVM verification environment

The [UVM verification README](https://github.com/pallavibehurageek-cyber/AXI4-Lite-PWM-Peripheral-RTL-UVM-Verification/blob/axi-pwm-uvm-verification/UVM_Verification/README.md) documents:
- Environment architecture and components
- Register model and bus adapter
- Directed and constrained-random sequences
- Read/write overlap and channel-skew scenarios
- Reset interruption tests
- Functional coverage model and SVA checks
- Questa/ModelSim compile and run commands
- Known RTL timing observations requiring review

## Waveform captures

### AXI4-Lite transactions

![AXI4-Lite transaction waveforms](pwm_transaction_waveforms.png)

### PWM peripheral simulation

![PWM peripheral simulation waveforms](pwm_peripheral_simulation.png)

## Known RTL timing observations

Source review of the current RTL identified two behaviors that should be reviewed before claiming strict AXI4-Lite protocol compliance:

1. The write FSM captures write data and updates the target register in the same sequential state in which it raises `WREADY`. This means the internal update can occur before the externally visible `WVALID && WREADY` handshake is sampled.
2. The read FSM refreshes `RDATA` while in its response state, including when `RVALID` is asserted and `RREADY` is low. A concurrent register update may therefore change the response payload while it is stalled.

These are source-level observations, not simulator-validated failure reports. The UVM scoreboard and SVA checker are intended to help investigate the behavior; simulator execution and any required RTL fixes are still outstanding.

## Concepts demonstrated

- AXI4-Lite slave interface design
- RTL finite-state machines
- Memory-mapped register design
- Byte-strobe handling
- PWM generation and duty-cycle control
- Status flags and interrupt signaling
- SystemVerilog/UVM verification architecture
- Scoreboarding, register abstraction and functional coverage
- Assertions and waveform-based debugging

## Author

**Pallavi Behura**

Electronics and Communication Engineering

Focus: RTL Design | Digital Hardware | Verification | AI/ML Hardware
