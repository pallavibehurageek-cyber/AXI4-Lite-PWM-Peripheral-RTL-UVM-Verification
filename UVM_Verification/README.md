# AXI4-Lite PWM — UVM Verification Environment

This directory contains a UVM-based verification environment for the repository's `axi4_lite_pwm` RTL peripheral in `../axi_pwm_peripheral.v`.

The environment is written around this DUT's actual register map and implemented behavior. It includes an AXI4-Lite agent, transaction monitor, reference scoreboard, functional coverage, register abstraction layer (RAL), directed and constrained-random sequences, and an SVA checker.

> **Current status:** The UVM source files and run scripts are present, but the environment has not yet been compiled or executed in a UVM/SVA-capable simulator. There are no verified pass results or measured functional-coverage results yet. Treat this as an implemented source-level verification environment pending simulator validation.

## Contents

```text
UVM_Verification/
├── axi_pwm_if.sv
├── axi_pwm_uvm_pkg.sv
├── axi_pwm_item.svh
├── axi_pwm_sequencer.svh
├── axi_pwm_driver.svh
├── axi_pwm_monitor.svh
├── axi_pwm_agent.svh
├── axi_pwm_scoreboard.svh
├── axi_pwm_coverage.svh
├── axi_pwm_env.svh
├── axi_pwm_sequences.svh
├── axi_pwm_test.svh
├── axi_pwm_sva_checker.sv
├── tb_axi_pwm_uvm.sv
├── ral/
│   ├── axi_pwm_reg_model.svh
│   └── axi_pwm_reg_adapter.svh
├── tests/
│   └── axi_pwm_testcases.svh
├── docs/
│   ├── verification_plan.md
│   ├── coverage_plan.md
│   └── ral_model.md
├── scripts/
│   ├── run_questa.sh
│   └── clean.sh
├── filelist.f
├── Makefile
├── run_questa.sh
└── .gitignore
```

## Verification architecture

```text
axi_pwm_uvm_test
    |
    v
axi_pwm_env
    |
    +-- axi_pwm_agent
    |      +-- axi_pwm_sequencer
    |      +-- axi_pwm_driver
    |      +-- axi_pwm_monitor
    |
    +-- axi_pwm_scoreboard
    +-- axi_pwm_coverage
    +-- axi_pwm_reg_block
    +-- axi_pwm_reg_adapter
    +-- uvm_reg_predictor

axi_pwm_sva_checker
    |
    +-- bound/instantiated with the DUT in tb_axi_pwm_uvm.sv
```

### Agent and transaction handling

- AW and W are driven independently, allowing address-first, data-first and same-cycle VALID presentation.
- Read and write driver workers operate independently, allowing one read and one write to be active concurrently.
- BREADY and RREADY delays exercise response backpressure.
- Driver response handling returns completed transactions to sequences and supports reset-aborted transfers.
- The monitor observes channel handshakes, reconstructs completed reads and writes, tracks AW/W presentation timing, and provides a separate write-capture event for the cycle-based reference model.

The environment models one active read and one active write at a time. It does not implement multiple outstanding transactions within either direction.

### Scoreboard

The scoreboard models the DUT's CONTROL, DUTY, STATUS and PERIOD registers, including reset values, implemented WSTRB lanes and STATUS write-one-to-clear behavior.

It also contains a cycle-based model for the PWM counter, breathing-mode duty ramp, overflow flag, `PWM_OUT` and `PWM_IRQ`. Register read responses are compared against modeled register snapshots.

The write-capture notification is separated from the completed write-response transaction so that the reference model can follow the current RTL's write-register update timing. This is intended to make the existing RTL behavior observable; it does not certify that the current write timing is protocol-compliant.

### Functional coverage

The coverage model includes samples/crosses for:
- Read and write transaction direction
- Mapped and unmapped addresses
- Write strobes
- AW/W presentation order and skew
- B and R response stalls
- Read/write overlap
- CONTROL enable and mode
- DUTY and PERIOD value ranges
- PWM output and interrupt behavior
- Reset assertion and release

Coverage definitions are present in source. Coverage percentages must be obtained from an actual simulator run; none are claimed here.

### Assertions

The standalone SVA checker includes checks/covers for channel VALID/payload stability, response stability under backpressure, response codes, reset behavior, handshakes, channel ordering, read/write overlap, PWM transitions and interrupt behavior.

The assertions have not yet been compiled or exercised. In particular, response-stability checks should be reviewed alongside the RTL timing observations below.

## DUT register model

| Address | Register | Implemented fields / behavior |
|---|---|---|
| `0x0` | CONTROL | bit 0: PWM enable; bit 1: fixed/breathing mode; byte lane 0 |
| `0x4` | DUTY | bits [7:0]: fixed-mode duty; byte lane 0 |
| `0x8` | STATUS | bit 0: enable state; bit 1: sticky overflow, write-one-to-clear through byte lane 0 |
| `0xC` | PERIOD | bits [15:0]: period; byte lanes 0 and 1 update independently |

Reset values modeled by the scoreboard and RAL model:

| Register | Reset value |
|---|---:|
| CONTROL | `0x00000000` |
| DUTY | `0x00000080` (128) |
| STATUS | `0x00000000` |
| PERIOD | `0x00000064` (100) |

Unmapped reads are expected to return zero. Unmapped writes are expected not to change the defined registers. Period zero is excluded from normal constrained-random operating traffic.

The RAL model contains the four registers, an AXI transaction adapter, and a UVM register predictor connected to the monitor's mapped-transaction analysis path.

## Sequences and tests

The default `axi_pwm_uvm_test` runs the following sequence set:

| Sequence | Purpose |
|---|---|
| `axi_pwm_smoke_seq` | Reset defaults, basic register access, fixed/breathing operation and status behavior |
| `axi_pwm_channel_skew_seq` | AW-first, W-first and simultaneous channel presentation |
| `axi_pwm_strobe_seq` | Byte-strobe behavior and STATUS W1C lane handling |
| `axi_pwm_unmapped_seq` | Unmapped read-zero and write-no-op behavior |
| `axi_pwm_backpressure_seq` | B-channel and R-channel response stalls |
| `axi_pwm_boundary_seq` | Boundary period/duty conditions and overflow behavior |
| `axi_pwm_random_reg_seq` | Constrained-random register access |
| `axi_pwm_concurrent_rw_seq` | Concurrent read and write activity |
| `axi_pwm_ral_seq` | Register-model frontdoor access |

Separate focused test classes are available:

| UVM test name | Focus |
|---|---|
| `axi_pwm_protocol_test` | Channel skew, strobes, unmapped accesses and backpressure |
| `axi_pwm_random_test` | Constrained-random register activity |
| `axi_pwm_concurrent_rw_test` | Concurrent read/write activity |
| `axi_pwm_ral_test` | RAL frontdoor access |
| `axi_pwm_pwm_features_test` | PWM smoke and boundary behavior |
| `axi_pwm_reset_test` | Reset during pending read/write responses and reset-value readback |

The in-flight reset scenario is run through the focused reset test; it is not part of the default sequence list.

## Running with Questa / ModelSim

### Requirements

- Siemens Questa or ModelSim with SystemVerilog and SVA support
- A compatible UVM library
- `vlog` and `vsim` available on `PATH`
- `UVM_HOME` set to the root of the UVM installation, containing `src/uvm_pkg.sv`

### Run the default test

From this directory:

```bash
export UVM_HOME=/path/to/uvm
bash run_questa.sh
```

The default test name is `axi_pwm_uvm_test`.

### Run a focused test

```bash
UVM_TESTNAME=axi_pwm_protocol_test bash run_questa.sh
UVM_TESTNAME=axi_pwm_random_test bash run_questa.sh
UVM_TESTNAME=axi_pwm_concurrent_rw_test bash run_questa.sh
UVM_TESTNAME=axi_pwm_ral_test bash run_questa.sh
UVM_TESTNAME=axi_pwm_pwm_features_test bash run_questa.sh
UVM_TESTNAME=axi_pwm_reset_test bash run_questa.sh
```

Or use the Makefile:

```bash
make sim UVM_TESTNAME=axi_pwm_ral_test
make clean
```

The run script compiles the repository RTL, interface, UVM package, SVA checker and testbench top. It then runs the selected test in command-line mode and requests a coverage summary. A successful script invocation and simulator pass must still be confirmed in an actual supported simulator.

## Known RTL timing observations

A source review of the current RTL identified two behaviors that require investigation:

1. **Write data capture timing:** the write FSM captures `WDATA` and updates the selected register in the sequential state in which it raises `WREADY`. As a result, the internal register update can occur before the external `WVALID && WREADY` handshake is sampled.
2. **Read response stability:** the read FSM refreshes `RDATA` while in its response state, including while `RVALID` is asserted and `RREADY` is low. A register change during that stall may alter the pending response payload.

These are observations from source inspection, not results from a simulator run. Review and correct the RTL behavior, where required, before claiming strict AXI4-Lite compliance. The scoreboard and SVA checks are intended to help expose and validate these cases once the environment is run.

## Validation still required

Before describing this environment as fully verified:

1. Compile the complete testbench with the target simulator and resolve any syntax, UVM API or elaboration issues.
2. Run the default test and every focused test, including reset interruption and concurrent read/write.
3. Debug scoreboard mismatches, especially cycle alignment, counter wrap, breathing-duty updates and reset timing.
4. Review assertion failures and confirm the assertions are checking the intended protocol conditions.
5. Inspect functional coverage results, identify uncovered bins and add tests where needed.
6. Review/fix the RTL timing observations and rerun regression against the corrected DUT.

Until these steps have been completed, this repository should be described as containing a UVM verification environment that is ready for simulator integration and validation—not as a regression that has already passed.

## Documentation

- [Verification plan](docs/verification_plan.md)
- [Coverage plan](docs/coverage_plan.md)
- [RAL model notes](docs/ral_model.md)
