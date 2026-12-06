# Register Abstraction Layer

The RAL model describes four 32-bit registers at byte offsets `0x0`, `0x4`, `0x8` and `0xC`.

- CONTROL: `enable[0]` and `mode[1]` are read/write.
- DUTY: `duty[7:0]` is read/write.
- STATUS: `enable_status[0]` is read-only and volatile; `overflow_flag[1]` is volatile write-one-to-clear.
- PERIOD: `period[15:0]` is read/write.

The bus adapter translates `uvm_reg_bus_op` to and from `axi_pwm_item`. The monitor feeds the UVM register predictor, so mirrored values are updated from observed bus traffic. Auto-prediction is disabled to avoid duplicate updates.

The register model describes software-visible access behavior in the existing RTL. It complements, rather than replaces, the independent scoreboard and protocol assertions.
