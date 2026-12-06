# AXI4-Lite PWM — UVM Verification

This directory adds a class-based UVM testbench, functional coverage, and a standalone SystemVerilog assertion checker for the existing axi4_lite_pwm RTL. The original RTL and legacy Verilog testbench remain unchanged.

## Environment architecture

~~~text
axi_pwm_uvm_test
  └── axi_pwm_env
       ├── axi_pwm_agent
       │    ├── axi_pwm_sequencer
       │    ├── axi_pwm_driver
       │    └── axi_pwm_monitor
       ├── axi_pwm_scoreboard
       └── axi_pwm_coverage

axi_pwm_sva_checker  (instantiated beside the DUT in tb_axi_pwm_uvm.sv)
~~~

The monitor reconstructs completed AXI4-Lite write and read transactions from the channel handshakes. The scoreboard maintains a reference model for CONTROL, DUTY, and PERIOD and checks register readback and OKAY responses. STATUS readback checks the live interrupt/overflow indication. The coverage subscriber samples transaction direction, register address, byte strobes, response codes, control mode/enable, duty and period ranges, PWM output level, and interrupt level.

## Verification scenarios

- Reset-value readback for CONTROL, DUTY, and PERIOD
- AXI4-Lite register reads and writes
- CONTROL enable and fixed-duty operation, including byte-strobe mask coverage
- PWM output activity and overflow/interrupt observation
- STATUS write-one-to-clear access
- Breathing-mode enable and sustained operation
- Low-byte, high-byte, and combined byte-strobe updates to PERIOD
- DUTY write/readback
- Constrained-random legal register accesses
- Scoreboard checks for register readback and OKAY responses
- SVA checks for VALID/payload stability until handshake and stable response payloads under backpressure
- SVA checks for OKAY response encoding and cover properties for channel transfers and PWM/IRQ activity

## Files

| File | Purpose |
|---|---|
| axi_pwm_if.sv | Virtual-interface bundle for AXI4-Lite and PWM signals |
| axi_pwm_uvm_pkg.sv | UVM package and class includes |
| axi_pwm_item.svh | Sequence item |
| axi_pwm_sequencer.svh | Typed UVM sequencer |
| axi_pwm_driver.svh | AXI4-Lite write/read driver with bounded handshake waits |
| axi_pwm_monitor.svh | Channel handshake monitor and transaction reconstruction |
| axi_pwm_agent.svh | Active UVM agent |
| axi_pwm_scoreboard.svh | Register reference model and readback checks |
| axi_pwm_coverage.svh | Transaction, control, datapath-range, and output functional coverage |
| axi_pwm_sequences.svh | Directed and constrained-random sequences |
| axi_pwm_env.svh | Environment connectivity |
| axi_pwm_test.svh | Top-level UVM test |
| axi_pwm_sva_checker.sv | Protocol assertions and cover properties |
| tb_axi_pwm_uvm.sv | Simulation top, DUT, checker, reset, and run_test |
| run_questa.sh | Questa compile/run helper |
| filelist.f | Simulator file list |

## Running with Questa/ModelSim and UVM

Use a simulator installation that supports SystemVerilog Assertions and UVM 1.2 (or a compatible IEEE 1800.2 implementation). Set UVM_HOME to the UVM installation directory, then:

~~~bash
cd UVM_Verification
export UVM_HOME=/path/to/uvm
bash run_questa.sh
~~~

The included test name is axi_pwm_uvm_test. The script compiles the original RTL with the UVM package, assertion checker, and testbench top, then runs the directed and random sequences.

## Scope and known limitations

- The environment targets the existing RTL interface and register behavior; it does not modify the DUT.
- The driver performs one read or write transaction at a time. It does not attempt concurrent AW/W issue or multiple outstanding transactions.
- The random sequence uses only the four implemented, aligned register addresses.
- The UVM/SVA suite is authored but requires compilation and execution in a UVM- and SVA-capable simulator before claiming simulator validation. Adding these source files alone is not evidence of a passing simulation.
