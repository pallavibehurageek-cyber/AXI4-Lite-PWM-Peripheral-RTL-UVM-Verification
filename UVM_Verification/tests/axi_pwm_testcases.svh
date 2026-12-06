class axi_pwm_protocol_test extends axi_pwm_uvm_test;
  `uvm_component_utils(axi_pwm_protocol_test)
  function new(string name = "axi_pwm_protocol_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  task run_phase(uvm_phase phase);
    axi_pwm_channel_skew_seq channel_seq;
    axi_pwm_strobe_seq strobe_seq;
    axi_pwm_unmapped_seq unmapped_seq;
    axi_pwm_backpressure_seq backpressure_seq;
    phase.raise_objection(this);
    wait (env.agent.vif.ARESETN === 1'b1);
    channel_seq = axi_pwm_channel_skew_seq::type_id::create("channel_seq");
    channel_seq.start(env.agent.sequencer);
    strobe_seq = axi_pwm_strobe_seq::type_id::create("strobe_seq");
    strobe_seq.start(env.agent.sequencer);
    unmapped_seq = axi_pwm_unmapped_seq::type_id::create("unmapped_seq");
    unmapped_seq.start(env.agent.sequencer);
    backpressure_seq = axi_pwm_backpressure_seq::type_id::create("backpressure_seq");
    backpressure_seq.start(env.agent.sequencer);
    phase.drop_objection(this);
  endtask
endclass

class axi_pwm_random_test extends axi_pwm_uvm_test;
  `uvm_component_utils(axi_pwm_random_test)
  function new(string name = "axi_pwm_random_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  task run_phase(uvm_phase phase);
    axi_pwm_random_reg_seq random_seq;
    phase.raise_objection(this);
    wait (env.agent.vif.ARESETN === 1'b1);
    random_seq = axi_pwm_random_reg_seq::type_id::create("random_seq");
    random_seq.start(env.agent.sequencer);
    phase.drop_objection(this);
  endtask
endclass

class axi_pwm_concurrent_rw_test extends axi_pwm_uvm_test;
  `uvm_component_utils(axi_pwm_concurrent_rw_test)
  function new(string name = "axi_pwm_concurrent_rw_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  task run_phase(uvm_phase phase);
    axi_pwm_concurrent_rw_seq concurrent_seq;
    phase.raise_objection(this);
    wait (env.agent.vif.ARESETN === 1'b1);
    concurrent_seq =
      axi_pwm_concurrent_rw_seq::type_id::create("concurrent_seq");
    concurrent_seq.start(env.agent.sequencer);
    phase.drop_objection(this);
  endtask
endclass

class axi_pwm_ral_test extends axi_pwm_uvm_test;
  `uvm_component_utils(axi_pwm_ral_test)
  function new(string name = "axi_pwm_ral_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  task run_phase(uvm_phase phase);
    axi_pwm_ral_seq ral_seq;
    phase.raise_objection(this);
    wait (env.agent.vif.ARESETN === 1'b1);
    ral_seq = axi_pwm_ral_seq::type_id::create("ral_seq");
    ral_seq.reg_model = env.reg_model;
    ral_seq.start(null);
    phase.drop_objection(this);
  endtask
endclass

class axi_pwm_pwm_features_test extends axi_pwm_uvm_test;
  `uvm_component_utils(axi_pwm_pwm_features_test)
  function new(string name = "axi_pwm_pwm_features_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  task run_phase(uvm_phase phase);
    axi_pwm_smoke_seq smoke_seq;
    axi_pwm_boundary_seq boundary_seq;
    phase.raise_objection(this);
    wait (env.agent.vif.ARESETN === 1'b1);
    smoke_seq = axi_pwm_smoke_seq::type_id::create("smoke_seq");
    smoke_seq.start(env.agent.sequencer);
    boundary_seq = axi_pwm_boundary_seq::type_id::create("boundary_seq");
    boundary_seq.start(env.agent.sequencer);
    phase.drop_objection(this);
  endtask
endclass

class axi_pwm_reset_test extends axi_pwm_uvm_test;
  `uvm_component_utils(axi_pwm_reset_test)
  function new(string name = "axi_pwm_reset_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  task run_phase(uvm_phase phase);
    axi_pwm_reset_inflight_seq reset_seq;
    uvm_status_e status;
    uvm_reg_data_t value;

    phase.raise_objection(this);
    wait (env.agent.vif.ARESETN === 1'b1);
    reset_seq = axi_pwm_reset_inflight_seq::type_id::create("reset_seq");
    reset_seq.start(env.agent.sequencer);

    repeat (2) @(posedge env.agent.vif.ACLK);
    env.reg_model.reset();

    env.reg_model.control_reg.read(status, value);
    if (status != UVM_IS_OK || value[1:0] != 2'b00)
      `uvm_error("RESET_CONTROL", "CONTROL reset readback mismatch")

    env.reg_model.duty_reg.read(status, value);
    if (status != UVM_IS_OK || value[7:0] != 8'd128)
      `uvm_error("RESET_DUTY", "DUTY reset readback mismatch")

    env.reg_model.period_reg.read(status, value);
    if (status != UVM_IS_OK || value[15:0] != 16'd100)
      `uvm_error("RESET_PERIOD", "PERIOD reset readback mismatch")

    env.reg_model.status_reg.read(status, value);
    if (status != UVM_IS_OK || value[1:0] != 2'b00)
      `uvm_error("RESET_STATUS", "STATUS reset readback mismatch")

    phase.drop_objection(this);
  endtask
endclass
