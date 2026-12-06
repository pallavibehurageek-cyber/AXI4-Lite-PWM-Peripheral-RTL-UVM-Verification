# Functional Coverage Plan

## Transaction coverage

| Coverpoint | Intended bins |
|---|---|
| Direction | read, write |
| Register address | CONTROL, DUTY, STATUS, PERIOD, unmapped/default address |
| WSTRB | no byte, lane 0, lane 1, lanes 0-1, all lanes, other masks; directed checks for ignored lanes |
| Response | OKAY; unexpected response is illegal for this DUT |
| AW/W order | AW presented first, W presented first |
| AW/W timing | same presentation cycle, different cycles, short skew, longer skew |
| B response stall | no stall, short stall, longer stall |
| R response stall | no stall, short stall, longer stall |
| Read/write overlap | serialized traffic, simultaneous read and write active |
| Cross coverage | direction x address; address x WSTRB |

## Peripheral coverage

| Coverpoint | Intended bins |
|---|---|
| CONTROL enable | disabled, enabled |
| CONTROL mode | fixed, breathing |
| Cross | enable x mode |
| DUTY | zero, low, mid, high, maximum |
| PERIOD | short, medium, long |
| PWM output | low, high |
| Interrupt | inactive, active |
| Cross | PWM output x interrupt |
| Reset | asserted, released |

## Coverage closure

A covergroup percentage is not proof that the design is correct. Review uncovered bins, verify that each bin is reachable and meaningful for this DUT, and retain the simulator database and run log for every reported regression. Do not waive an unreachable bin without documenting the hardware limitation.
