# Verification Plan

## DUT contract

The environment verifies the existing `axi4_lite_pwm` RTL without modifying the design.

| Address | Register | Read behavior | Write behavior |
|---|---|---|---|
| `0x0` | CONTROL | bit 0 = enable; bit 1 = fixed/breathing mode | byte lane 0 updates enable and mode |
| `0x4` | DUTY | bits [7:0] = fixed-mode duty | byte lane 0 updates duty |
| `0x8` | STATUS | bit 0 = enable state; bit 1 = sticky overflow | writing bit 1 as 1 with byte lane 0 enabled clears overflow |
| `0xC` | PERIOD | bits [15:0] = period in clock cycles | byte lanes 0 and 1 independently update period |

Reset values are CONTROL=0, DUTY=128, STATUS=0 and PERIOD=100.

The current RTL returns OKAY for all responses. Unmapped reads return zero. The test plan avoids using period zero as a normal operating value because the RTL compares the counter against period minus one.

## AXI4-Lite protocol scenarios

- Assert and release synchronous active-low reset.
- Present AW before W, W before AW, and both VALID signals together.
- Hold VALID and payload stable until each READY handshake.
- Apply B-channel response backpressure.
- Apply R-channel response backpressure.
- Exercise read-after-write and repeated accesses.
- Exercise each mapped register and relevant byte-strobe masks.
- Check response code stability and OKAY response encoding.

The DUT has independent read and write FSMs, each holding at most one request. The current UVM driver serializes complete sequence items, so it does not yet exercise overlapping read and write transactions. AW and W are driven independently within each write item.

## Peripheral scenarios

- Reset-value readback.
- PWM disabled and enabled.
- Fixed-mode duty values at zero, low, mid, high and maximum.
- Period and duty register readback, including a maximum-period write/readback.
- Independent low-byte and high-byte period writes.
- Breathing-mode operation over multiple PWM periods.
- Sticky overflow assertion after a counter wrap.
- Overflow clear using STATUS write-one-to-clear.
- PWM and IRQ output activity sampling.
- Duty-zero and near-full-scale PWM output checks over a complete programmed period.

## Test sequences and selectable tests

| Sequence or test | Objective |
|---|---|
| `axi_pwm_smoke_seq` | reset values, register programming, fixed/breathing modes and overflow |
| `axi_pwm_channel_skew_seq` | independent AW/W launch timing and ordering |
| `axi_pwm_strobe_seq` | WSTRB behavior across writable registers |
| `axi_pwm_backpressure_seq` | BREADY and RREADY stalls |
| `axi_pwm_boundary_seq` | duty 0/255 and maximum/short period boundaries |
| `axi_pwm_random_reg_seq` | constrained-random mapped register accesses |
| `axi_pwm_ral_seq` | RAL frontdoor read/write through the bus adapter |
| `axi_pwm_protocol_test` | protocol skew, strobes and response backpressure |
| `axi_pwm_random_test` | constrained-random traffic |
| `axi_pwm_ral_test` | RAL adapter and predictor path |
| `axi_pwm_pwm_features_test` | fixed/breathing mode and PWM boundary behavior |
| `axi_pwm_reset_test` | reset while idle and reset-value readback |

## Checking strategy

The monitor reconstructs completed transactions from channel handshakes. The scoreboard maintains a register reference model and a cycle-based sticky-overflow model. Read data and response codes are checked against the model. A UVM register predictor updates RAL mirror values from observed bus transactions.

SVA checks payload stability during request stalls, response stability under backpressure, response codes, reset behavior, and protocol/peripheral activity coverage.

## Limitations

- The DUT supports one outstanding transaction at a time; the environment does not claim pipelined or multi-outstanding support.
- The current RTL has no error response path, so the testbench does not invent SLVERR or DECERR behavior.
- Period zero is excluded from normal randomized operation.
- A passing regression, assertion status and coverage closure must be established from simulator logs; source code alone is not proof of verification.
