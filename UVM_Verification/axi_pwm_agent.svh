class axi_pwm_agent extends uvm_agent;
  `uvm_component_utils(axi_pwm_agent)

  virtual axi_pwm_if vif;
  axi_pwm_sequencer sequencer;
  axi_pwm_driver    driver;
  axi_pwm_monitor   monitor;

  function new(string name = "axi_pwm_agent", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db #(virtual axi_pwm_if)::get(this, "", "vif", vif))
      `uvm_fatal("NOVIF", "axi_pwm_if was not supplied to axi_pwm_agent")

    monitor = axi_pwm_monitor::type_id::create("monitor", this);
    if (get_is_active() == UVM_ACTIVE) begin
      sequencer = axi_pwm_sequencer::type_id::create("sequencer", this);
      driver    = axi_pwm_driver::type_id::create("driver", this);
      sequencer.vif = vif;
      uvm_config_db #(virtual axi_pwm_if)::set(this, "driver", "vif", vif);
      uvm_config_db #(virtual axi_pwm_if)::set(this, "monitor", "vif", vif);
    end
    else begin
      uvm_config_db #(virtual axi_pwm_if)::set(this, "monitor", "vif", vif);
    end
  endfunction

  function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);
    if (get_is_active() == UVM_ACTIVE)
      driver.seq_item_port.connect(sequencer.seq_item_export);
  endfunction
endclass
