class axi_pwm_sequencer extends uvm_sequencer #(axi_pwm_item);
  `uvm_component_utils(axi_pwm_sequencer)

  virtual axi_pwm_if vif;

  function new(string name = "axi_pwm_sequencer", uvm_component parent = null);
    super.new(name, parent);
  endfunction
endclass
