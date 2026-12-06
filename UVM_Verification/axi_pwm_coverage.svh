class axi_pwm_coverage extends uvm_subscriber #(axi_pwm_item);
  `uvm_component_utils(axi_pwm_coverage)

  virtual axi_pwm_if vif;

  bit        cov_is_write;
  bit [3:0]  cov_addr;
  bit [3:0]  cov_strb;
  bit [1:0]  cov_resp;
  bit        cov_pwm_level;
  bit        cov_irq_level;
  bit        cov_control_enable;
  bit        cov_control_mode;
  bit [7:0]  cov_duty_value;
  bit [15:0] cov_period_value;

  covergroup transaction_cg;
    option.per_instance = 1;
    cp_direction: coverpoint cov_is_write {
      bins read  = {1'b0};
      bins write = {1'b1};
    }
    cp_address: coverpoint cov_addr {
      bins control = {4'h0};
      bins duty    = {4'h4};
      bins status  = {4'h8};
      bins period  = {4'hC};
    }
    cp_strobe: coverpoint cov_strb {
      bins byte0      = {4'b0001};
      bins byte1      = {4'b0010};
      bins low_half   = {4'b0011};
      bins all_bytes  = {4'b1111};
      bins other_mask = default;
    }
    cp_response: coverpoint cov_resp {
      bins okay = {2'b00};
      illegal_bins non_okay = default;
    }
    direction_x_address: cross cp_direction, cp_address;
  endgroup

  covergroup control_cg;
    option.per_instance = 1;
    cp_enable: coverpoint cov_control_enable { bins disabled = {0}; bins enabled = {1}; }
    cp_mode: coverpoint cov_control_mode { bins fixed = {0}; bins breathing = {1}; }
    enable_x_mode: cross cp_enable, cp_mode;
  endgroup

  covergroup duty_cg;
    option.per_instance = 1;
    cp_duty: coverpoint cov_duty_value {
      bins zero = {0};
      bins low = {[1:63]};
      bins mid = {[64:191]};
      bins high = {[192:254]};
      bins maximum = {255};
    }
  endgroup

  covergroup period_cg;
    option.per_instance = 1;
    cp_period: coverpoint cov_period_value {
      bins short_period = {[1:63]};
      bins medium_period = {[64:255]};
      bins long_period = {[256:65535]};
    }
  endgroup

  covergroup output_cg;
    option.per_instance = 1;
    cp_pwm: coverpoint cov_pwm_level {
      bins low  = {1'b0};
      bins high = {1'b1};
    }
    cp_irq: coverpoint cov_irq_level {
      bins inactive = {1'b0};
      bins active   = {1'b1};
    }
    pwm_x_irq: cross cp_pwm, cp_irq;
  endgroup

  function new(string name = "axi_pwm_coverage", uvm_component parent = null);
    super.new(name, parent);
    transaction_cg = new();
    control_cg = new();
    duty_cg = new();
    period_cg = new();
    output_cg = new();
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db #(virtual axi_pwm_if)::get(this, "", "vif", vif))
      `uvm_fatal("NOVIF", "axi_pwm_if was not supplied to axi_pwm_coverage")
  endfunction

  function void write(axi_pwm_item tr);
    cov_is_write = tr.is_write;
    cov_addr      = tr.addr;
    cov_strb      = tr.strb;
    cov_resp      = tr.resp;
    transaction_cg.sample();
    if (tr.is_write && tr.addr == 4'h0) begin
      cov_control_enable = tr.data[0];
      cov_control_mode   = tr.data[1];
      control_cg.sample();
    end
    if (tr.is_write && tr.addr == 4'h4) begin
      cov_duty_value = tr.data[7:0];
      duty_cg.sample();
    end
    if (tr.is_write && tr.addr == 4'hC) begin
      cov_period_value = tr.data[15:0];
      period_cg.sample();
    end
  endfunction

  task run_phase(uvm_phase phase);
    forever begin
      @(posedge vif.ACLK);
      if (vif.ARESETN) begin
        cov_pwm_level = vif.PWM_OUT;
        cov_irq_level = vif.PWM_IRQ;
        output_cg.sample();
      end
    end
  endtask

  function void report_phase(uvm_phase phase);
    super.report_phase(phase);
    `uvm_info("COVERAGE_SUMMARY", $sformatf("Transaction=%0.2f%% Control=%0.2f%% Duty=%0.2f%% Period=%0.2f%% Output/IRQ=%0.2f%%", transaction_cg.get_coverage(), control_cg.get_coverage(), duty_cg.get_coverage(), period_cg.get_coverage(), output_cg.get_coverage()), UVM_NONE)
  endfunction
endclass
