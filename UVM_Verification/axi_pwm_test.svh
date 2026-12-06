class axi_pwm_uvm_test extends uvm_test;
  `uvm_component_utils(axi_pwm_uvm_test)
  axi_pwm_env env;

  function new(string name = "axi_pwm_uvm_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    env = axi_pwm_env::type_id::create("env", this);
  endfunction

  task run_phase(uvm_phase phase);
    axi_pwm_smoke_seq smoke_seq;
    axi_pwm_channel_skew_seq channel_seq;
    axi_pwm_strobe_seq strobe_seq;
    axi_pwm_unmapped_seq unmapped_seq;
    axi_pwm_backpressure_seq backpressure_seq;
    axi_pwm_boundary_seq boundary_seq;
    axi_pwm_random_reg_seq random_seq;
    axi_pwm_concurrent_rw_seq concurrent_seq;
    axi_pwm_ral_seq ral_seq;

    phase.raise_objection(this);
    wait (env.agent.vif.ARESETN === 1'b1);
    repeat (2) @(posedge env.agent.vif.ACLK);

    smoke_seq = axi_pwm_smoke_seq::type_id::create("smoke_seq");
    smoke_seq.start(env.agent.sequencer);

    channel_seq = axi_pwm_channel_skew_seq::type_id::create("channel_seq");
    channel_seq.start(env.agent.sequencer);

    strobe_seq = axi_pwm_strobe_seq::type_id::create("strobe_seq");
    strobe_seq.start(env.agent.sequencer);

    unmapped_seq = axi_pwm_unmapped_seq::type_id::create("unmapped_seq");
    unmapped_seq.start(env.agent.sequencer);

    backpressure_seq =
      axi_pwm_backpressure_seq::type_id::create("backpressure_seq");
    backpressure_seq.start(env.agent.sequencer);

    boundary_seq = axi_pwm_boundary_seq::type_id::create("boundary_seq");
    boundary_seq.start(env.agent.sequencer);

    random_seq = axi_pwm_random_reg_seq::type_id::create("random_seq");
    random_seq.start(env.agent.sequencer);

    concurrent_seq =
      axi_pwm_concurrent_rw_seq::type_id::create("concurrent_seq");
    concurrent_seq.start(env.agent.sequencer);

    ral_seq = axi_pwm_ral_seq::type_id::create("ral_seq");
    ral_seq.reg_model = env.reg_model;
    ral_seq.start(null);

    repeat (5) @(posedge env.agent.vif.ACLK);
    phase.drop_objection(this);
  endtask
endclass
