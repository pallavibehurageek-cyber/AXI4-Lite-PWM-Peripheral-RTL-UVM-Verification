class axi_pwm_env extends uvm_env;
  `uvm_component_utils(axi_pwm_env)

  axi_pwm_agent agent;
  axi_pwm_scoreboard scoreboard;
  axi_pwm_coverage coverage;
  axi_pwm_reg_block reg_model;
  axi_pwm_reg_adapter reg_adapter;
  uvm_reg_predictor #(axi_pwm_item) reg_predictor;

  function new(string name = "axi_pwm_env", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    agent = axi_pwm_agent::type_id::create("agent", this);
    scoreboard = axi_pwm_scoreboard::type_id::create("scoreboard", this);
    coverage = axi_pwm_coverage::type_id::create("coverage", this);

    reg_model = axi_pwm_reg_block::type_id::create("reg_model");
    reg_model.build();
    reg_model.lock_model();

    reg_adapter = axi_pwm_reg_adapter::type_id::create("reg_adapter");
    reg_predictor =
      uvm_reg_predictor #(axi_pwm_item)::type_id::create("reg_predictor", this);
  endfunction

  function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);
    agent.monitor.analysis_port.connect(scoreboard.analysis_export);
    agent.monitor.write_commit_port.connect(scoreboard.commit_export);
    agent.monitor.analysis_port.connect(coverage.analysis_export);

    reg_predictor.map = reg_model.default_map;
    reg_predictor.adapter = reg_adapter;
    reg_model.default_map.set_sequencer(agent.sequencer, reg_adapter);
    reg_model.default_map.set_auto_predict(0);
    agent.monitor.ral_analysis_port.connect(reg_predictor.bus_in);
  endfunction
endclass
