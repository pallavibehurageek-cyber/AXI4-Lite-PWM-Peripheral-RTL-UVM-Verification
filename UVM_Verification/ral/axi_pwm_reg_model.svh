class axi_pwm_control_reg extends uvm_reg;
  rand uvm_reg_field enable;
  rand uvm_reg_field mode;
  `uvm_object_utils(axi_pwm_control_reg)
  function new(string name = "control_reg");
    super.new(name, 32, UVM_NO_COVERAGE);
  endfunction
  function void build();
    enable = uvm_reg_field::type_id::create("enable");
    mode = uvm_reg_field::type_id::create("mode");
    enable.configure(this, 1, 0, "RW", 0, 0, 1, 1, 0);
    mode.configure(this, 1, 1, "RW", 0, 0, 1, 1, 0);
  endfunction
endclass

class axi_pwm_duty_reg extends uvm_reg;
  rand uvm_reg_field duty;
  `uvm_object_utils(axi_pwm_duty_reg)
  function new(string name = "duty_reg");
    super.new(name, 32, UVM_NO_COVERAGE);
  endfunction
  function void build();
    duty = uvm_reg_field::type_id::create("duty");
    duty.configure(this, 8, 0, "RW", 0, 8'd128, 1, 1, 0);
  endfunction
endclass

class axi_pwm_status_reg extends uvm_reg;
  rand uvm_reg_field enable_status;
  rand uvm_reg_field overflow_flag;
  `uvm_object_utils(axi_pwm_status_reg)
  function new(string name = "status_reg");
    super.new(name, 32, UVM_NO_COVERAGE);
  endfunction
  function void build();
    enable_status = uvm_reg_field::type_id::create("enable_status");
    overflow_flag = uvm_reg_field::type_id::create("overflow_flag");
    enable_status.configure(this, 1, 0, "RO", 1, 0, 1, 0, 0);
    overflow_flag.configure(this, 1, 1, "W1C", 1, 0, 1, 0, 0);
  endfunction
endclass

class axi_pwm_period_reg extends uvm_reg;
  rand uvm_reg_field period;
  `uvm_object_utils(axi_pwm_period_reg)
  function new(string name = "period_reg");
    super.new(name, 32, UVM_NO_COVERAGE);
  endfunction
  function void build();
    period = uvm_reg_field::type_id::create("period");
    period.configure(this, 16, 0, "RW", 0, 16'd100, 1, 1, 0);
  endfunction
endclass

class axi_pwm_reg_block extends uvm_reg_block;
  `uvm_object_utils(axi_pwm_reg_block)

  rand axi_pwm_control_reg control_reg;
  rand axi_pwm_duty_reg duty_reg;
  rand axi_pwm_status_reg status_reg;
  rand axi_pwm_period_reg period_reg;

  function new(string name = "axi_pwm_reg_block");
    super.new(name, UVM_NO_COVERAGE);
  endfunction

  function void build();
    default_map = create_map("default_map", 'h0, 4, UVM_LITTLE_ENDIAN, 1);

    control_reg = axi_pwm_control_reg::type_id::create("control_reg");
    control_reg.configure(this);
    control_reg.build();
    default_map.add_reg(control_reg, 'h0, "RW");

    duty_reg = axi_pwm_duty_reg::type_id::create("duty_reg");
    duty_reg.configure(this);
    duty_reg.build();
    default_map.add_reg(duty_reg, 'h4, "RW");

    status_reg = axi_pwm_status_reg::type_id::create("status_reg");
    status_reg.configure(this);
    status_reg.build();
    default_map.add_reg(status_reg, 'h8, "RW");

    period_reg = axi_pwm_period_reg::type_id::create("period_reg");
    period_reg.configure(this);
    period_reg.build();
    default_map.add_reg(period_reg, 'hC, "RW");
  endfunction
endclass
