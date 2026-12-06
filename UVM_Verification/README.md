# AXI4-Lite PWM UVM Verification

A UVM-based verification environment for the repository's `axi4_lite_pwm` peripheral. The testbench targets the actual RTL register map and protocol behavior.

## Directory layout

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
└── .gitignore
```

## Verification architecture

```text
axi_pwm_uvm_test
  └── axi_pwm_env
       ├── axi_pwm_agent
       │    ├── axi_pwm_sequencer
       │    ├── axi_pwm_driver
       │    └── axi_pwm_monitor
       ├── axi_pwm_scoreboard
       ├── axi_pwm_coverage
       ├── axi_pwm_reg_block
       ├── axi_pwm_reg_adapter
       └── uvm_reg_predictor

axi_pwm_sva_checker
  └── instantiated alongside the DUT in tb_axi_pwm_uvm.sv
```

## Included verification capabilities

- Independent AW and W launch timing, including AW-first, W-first and simultaneous VALID presentation.
- Independent read and write workers, allowing one read and one write transaction to be active at the same time.
- B-channel and R-channel backpressure with bounded driver timeouts.
- Explicit UVM driver responses, including reset-aborted transfers and the RAL frontdoor path.
- VALID/payload stability assertions and response stability assertions.
- Protocol monitor with completed-transaction reconstruction and DUT-timed write-capture notification for the reference model.
- Reference-model checking for CONTROL, DUTY, STATUS and PERIOD.
- Cycle-based counter and breathing-duty reference model, with PWM_OUT/PWM_IRQ checked every clock and STATUS write-one-to-clear checking.
- UVM RAL register block, AXI4-Lite bus adapter and monitor-driven predictor.
- Directed, constrained-random, concurrent read/write and RAL frontdoor sequences.
- Reset while write and read responses are pending, followed by reset-value readback.
- Unmapped read-zero and unmapped write-no-op behavior, plus ignored WSTRB lanes.
- Functional coverage for transaction direction, mapped/unmapped address, WSTRB, AW/W presentation skew, response stalls, read/write overlap, register value ranges, PWM output, IRQ and reset.
- Focused test classes for protocol, random, concurrent read/write, RAL, PWM features and reset.
- Questa compile/run and clean scripts, file list and Makefile.

## Register model

| Address | Register | Implemented behavior |
|---|---|---|
| `0x0` | CONTROL | bit 0 enable; bit 1 fixed/breathing mode |
| `0x4` | DUTY | bits [7:0] fixed-mode duty |
| `0x8` | STATUS | bit 0 enable state; bit 1 sticky overflow, write-one-to-clear |
| `0xC` | PERIOD | bits [15:0] period; byte lanes 0 and 1 update independently |

The reset values modeled are CONTROL=0, DUTY=128, STATUS=0 and PERIOD=100. Details are in [verification_plan.md](docs/verification_plan.md).

## Run with Questa / ModelSim

Use a simulator installation with SystemVerilog Assertions and a compatible UVM library. Set `UVM_HOME` to the UVM installation root:

```bash
cd UVM_Verification
export UVM_HOME=/path/to/uvm
bash run_questa.sh
```

The default `axi_pwm_uvm_test` runs the complete directed, boundary, protocol, backpressure, constrained-random, concurrent read/write and RAL sequence set. Run a focused test by setting `UVM_TESTNAME`, for example:

```bash
UVM_TESTNAME=axi_pwm_protocol_test bash run_questa.sh
UVM_TESTNAME=axi_pwm_random_test bash run_questa.sh
UVM_TESTNAME=axi_pwm_concurrent_rw_test bash run_questa.sh
UVM_TESTNAME=axi_pwm_ral_test bash run_questa.sh
UVM_TESTNAME=axi_pwm_pwm_features_test bash run_questa.sh
UVM_TESTNAME=axi_pwm_reset_test bash run_questa.sh
```

Or use `make sim UVM_TESTNAME=axi_pwm_ral_test`. To remove generated simulator files, run `make clean`.

The helper compiles the repository RTL, interface, UVM package, SVA checker and testbench top. It requests assertion and functional coverage reporting.

## Verification status and scope

The source-level environment now includes separate read and write workers and explicit sequence responses. It has **not** been compiled or executed in a UVM/SVA-capable simulator in this workspace. A successful compile, directed run, random regression, concurrent read/write run, reset stress run, RAL run, assertion review and coverage analysis are still required before claiming a passing verification result.

The DUT has independent read and write FSMs. The testbench supports one active read and one active write at a time; it does not claim multiple outstanding reads or multiple outstanding writes. Period zero is excluded from normal operating traffic.

### RTL timing observation

The current RTL raises `WREADY` using a nonblocking assignment in the same sequential block that captures `WDATA` and updates the target register. Consequently, the internal register update occurs on the first `WVALID` cycle after the address phase, one clock before the externally visible `WVALID && WREADY` sampling edge. The read FSM also refreshes `RDATA` on every response-state clock, even when `RVALID` is asserted and `RREADY` is low. If a register changes during that stall, `RDATA` may change while the response is pending. The scoreboard's separate write-capture event mirrors the existing write timing, and SVA checks read-response stability. Review and correct these DUT behaviors before claiming strict AXI4-Lite protocol compliance.
