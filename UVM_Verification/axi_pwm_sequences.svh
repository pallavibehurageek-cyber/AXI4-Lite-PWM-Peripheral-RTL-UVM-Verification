class axi_pwm_base_seq extends uvm_sequence #(axi_pwm_item);
  `uvm_object_utils(axi_pwm_base_seq)
  `uvm_declare_p_sequencer(axi_pwm_sequencer)

  function new(string name = "axi_pwm_base_seq");
    super.new(name);
  endfunction

  task automatic write_reg(bit [3:0] addr, bit [31:0] data, bit [3:0] strb);
    axi_pwm_item req;
    req = axi_pwm_item::type_id::create("write_req");
    start_item(req);
    req.is_write = 1'b1;
    req.addr     = addr;
    req.data     = data;
    req.strb     = strb;
    finish_item(req);
  endtask

  task automatic read_reg(bit [3:0] addr);
    axi_pwm_item req;
    req = axi_pwm_item::type_id::create("read_req");
    start_item(req);
    req.is_write = 1'b0;
    req.addr     = addr;
    req.data     = '0;
    req.strb     = '0;
    finish_item(req);
  endtask
endclass

class axi_pwm_smoke_seq extends axi_pwm_base_seq;
  `uvm_object_utils(axi_pwm_smoke_seq)

  function new(string name = "axi_pwm_smoke_seq");
    super.new(name);
  endfunction

  task body();
    `uvm_info("PWM_SEQ", "Starting directed AXI4-Lite PWM register and mode checks", UVM_LOW)

    read_reg(4'h0);
    read_reg(4'h4);
    read_reg(4'hC);

    write_reg(4'hC, 32'd40, 4'b0011);
    write_reg(4'h4, 32'd64, 4'b0001);
    write_reg(4'h0, 32'd1, 4'b1111);

    repeat (160) @(posedge p_sequencer.vif.ACLK);
    read_reg(4'h0);
    read_reg(4'h4);
    read_reg(4'hC);
    read_reg(4'h8);

    write_reg(4'h8, 32'd2, 4'b0001);
    read_reg(4'h8);

    write_reg(4'h0, 32'd3, 4'b0001);
    repeat (320) @(posedge p_sequencer.vif.ACLK);

    write_reg(4'h0, 32'd0, 4'b0001);
    write_reg(4'hC, 32'h0000_012C, 4'b0011);
    write_reg(4'hC, 32'h0000_0040, 4'b0001);
    write_reg(4'hC, 32'h0000_0000, 4'b0010);
    read_reg(4'hC);
    write_reg(4'h4, 32'h0000_00A5, 4'b0001);
    read_reg(4'h4);

    `uvm_info("PWM_SEQ", "Directed AXI4-Lite PWM sequence completed", UVM_LOW)
  endtask
endclass

class axi_pwm_random_reg_seq extends axi_pwm_base_seq;
  `uvm_object_utils(axi_pwm_random_reg_seq)

  function new(string name = "axi_pwm_random_reg_seq");
    super.new(name);
  endfunction

  task body();
    axi_pwm_item req;

    repeat (40) begin
      req = axi_pwm_item::type_id::create("random_reg_item");
      start_item(req);
      if (!req.randomize() with {
        is_write dist {1'b1 := 1, 1'b0 := 1};
        addr inside {4'h0, 4'h4, 4'h8, 4'hC};
        if (!is_write) {
          data == 32'd0;
          strb == 4'b0000;
        }
        if (is_write && addr == 4'h0) {
          data inside {[32'd0:32'd3]};
          strb inside {4'b0001, 4'b1111};
        }
        if (is_write && addr == 4'h4) {
          data inside {[32'd0:32'd255]};
          strb inside {4'b0001, 4'b1111};
        }
        if (is_write && addr == 4'h8) {
          data inside {32'd0, 32'd2};
          strb == 4'b0001;
        }
        if (is_write && addr == 4'hC) {
          data[15:0] inside {[16'd16:16'd200]};
          strb inside {4'b0001, 4'b0010, 4'b0011};
        }
      })
        `uvm_fatal("RAND_FAIL", "Could not randomize a legal AXI4-Lite PWM register transaction")
      finish_item(req);
    end
  endtask
endclass
