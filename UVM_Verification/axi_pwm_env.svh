class axi_pwm_env extends uvm_env;
  `uvm_component_utils(axi_pwm_env)

  axi_pwm_agent      agent;
  axi_pwm_scoreboard scoreboard;
  axi_pwm_coverage   coverage;

  function new(string name = "axi_pwm_env", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    agent      = axi_pwm_agent::type_id::create("agent", this);
    scoreboard = axi_pwm_scoreboard::type_id::create("scoreboard", this);
    coverage   = axi_pwm_coverage::type_id::create("coverage", this);
  endfunction

  function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);
    agent.monitor.analysis_port.connect(scoreboard.analysis_export);
    agent.monitor.analysis_port.connect(coverage.analysis_export);
  endfunction
endclass
