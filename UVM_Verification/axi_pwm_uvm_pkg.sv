package axi_pwm_uvm_pkg;
  import uvm_pkg::*;
  `include "uvm_macros.svh"

  `include "axi_pwm_item.svh"
  `include "axi_pwm_sequencer.svh"
  `include "axi_pwm_driver.svh"
  `include "axi_pwm_monitor.svh"
  `include "axi_pwm_agent.svh"
  `include "ral/axi_pwm_reg_model.svh"
  `include "ral/axi_pwm_reg_adapter.svh"
  `include "axi_pwm_scoreboard.svh"
  `include "axi_pwm_coverage.svh"
  `include "axi_pwm_env.svh"
  `include "axi_pwm_sequences.svh"
  `include "axi_pwm_test.svh"
  `include "tests/axi_pwm_testcases.svh"
endpackage
