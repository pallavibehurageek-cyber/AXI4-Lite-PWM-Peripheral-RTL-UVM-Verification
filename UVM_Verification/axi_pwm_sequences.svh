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
    bit [3:0] addr;
    bit [31:0] data;
    bit [3:0] strb;
    int sel;

    repeat (40) begin
      sel  = $urandom_range(0, 3);
      addr = sel * 4;
      if ($urandom_range(0, 1)) begin
        data = $urandom;
        strb = 4'b0001;
        case (addr)
          4'h0: data = $urandom_range(0, 3);
          4'h4: data = $urandom_range(0, 255);
          4'h8: data = ($urandom_range(0, 1) ? 32'd2 : 32'd0);
          4'hC: begin
            data = $urandom_range(16, 200);
            case ($urandom_range(0, 2))
              0: strb = 4'b0001;
              1: strb = 4'b0010;
              default: strb = 4'b0011;
            endcase
          end
          default: data = '0;
        endcase
        write_reg(addr, data, strb);
      end
      else begin
        read_reg(addr);
      end
    end
  endtask
endclass
