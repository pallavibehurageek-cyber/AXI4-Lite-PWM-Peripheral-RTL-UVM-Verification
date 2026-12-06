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
    axi_pwm_smoke_seq      smoke_seq;
    axi_pwm_random_reg_seq random_seq;

    phase.raise_objection(this);
    smoke_seq = axi_pwm_smoke_seq::type_id::create("smoke_seq");
    smoke_seq.start(env.agent.sequencer);

    random_seq = axi_pwm_random_reg_seq::type_id::create("random_seq");
    random_seq.start(env.agent.sequencer);

    repeat (5) @(posedge env.agent.vif.ACLK);
    phase.drop_objection(this);
  endtask
endclass
