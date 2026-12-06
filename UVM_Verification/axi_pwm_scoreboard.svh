class axi_pwm_scoreboard extends uvm_subscriber #(axi_pwm_item);
  `uvm_component_utils(axi_pwm_scoreboard)

  virtual axi_pwm_if vif;
  bit        model_enable = 1'b0;
  bit        model_mode   = 1'b0;
  bit [7:0]  model_duty   = 8'd128;
  bit [15:0] model_period = 16'd100;
  int unsigned checked_reads;
  int unsigned checked_writes;

  function new(string name = "axi_pwm_scoreboard", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db #(virtual axi_pwm_if)::get(this, "", "vif", vif))
      `uvm_fatal("NOVIF", "axi_pwm_if was not supplied to axi_pwm_scoreboard")
  endfunction

  function void write(axi_pwm_item tr);
    bit [31:0] expected;

    if (tr.resp !== 2'b00)
      `uvm_error("AXI_RESP", $sformatf("Expected OKAY response, got %0b for address 0x%0h", tr.resp, tr.addr))

    if (tr.is_write) begin
      checked_writes++;
      case (tr.addr)
        4'h0: begin
          if (tr.strb[0]) begin
            model_enable = tr.data[0];
            model_mode   = tr.data[1];
          end
        end
        4'h4: begin
          if (tr.strb[0]) model_duty = tr.data[7:0];
        end
        4'h8: begin
          // STATUS bit 1 is write-one-to-clear in the RTL.
        end
        4'hC: begin
          if (tr.strb[0]) model_period[7:0]  = tr.data[7:0];
          if (tr.strb[1]) model_period[15:8] = tr.data[15:8];
        end
        default: `uvm_error("SB_ADDR", $sformatf("Unexpected write address 0x%0h", tr.addr))
      endcase
    end
    else begin
      checked_reads++;
      case (tr.addr)
        4'h0: expected = {30'b0, model_mode, model_enable};
        4'h4: expected = {24'b0, model_duty};
        4'h8: expected = {30'b0, vif.PWM_IRQ, model_enable};
        4'hC: expected = {16'b0, model_period};
        default: expected = 32'hx;
      endcase

      if (tr.read_data !== expected)
        `uvm_error("REG_MISMATCH", $sformatf("Read mismatch at 0x%0h: expected 0x%08h, received 0x%08h", tr.addr, expected, tr.read_data))
      else
        `uvm_info("REG_MATCH", $sformatf("Readback matched at 0x%0h: 0x%08h", tr.addr, tr.read_data), UVM_LOW)
    end
  endfunction

  function void report_phase(uvm_phase phase);
    super.report_phase(phase);
    `uvm_info("SCOREBOARD_SUMMARY", $sformatf("Checked %0d writes and %0d reads", checked_writes, checked_reads), UVM_NONE)
  endfunction
endclass
