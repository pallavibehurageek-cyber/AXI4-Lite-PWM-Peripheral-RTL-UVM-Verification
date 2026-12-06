class axi_pwm_driver extends uvm_driver #(axi_pwm_item);
  `uvm_component_utils(axi_pwm_driver)

  virtual axi_pwm_if vif;
  localparam int unsigned MAX_WAIT_CYCLES = 1000;

  function new(string name = "axi_pwm_driver", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db #(virtual axi_pwm_if)::get(this, "", "vif", vif))
      `uvm_fatal("NOVIF", "axi_pwm_if was not supplied to axi_pwm_driver")
  endfunction

  task automatic drive_aw(bit [3:0] address, int unsigned delay_cycles);
    int unsigned cycles;
    repeat (delay_cycles) @(negedge vif.ACLK);
    @(negedge vif.ACLK);
    vif.AWADDR = address;
    vif.AWVALID = 1'b1;
    cycles = 0;
    forever begin
      @(posedge vif.ACLK);
      if (vif.AWREADY === 1'b1) break;
      cycles++;
      if (cycles >= MAX_WAIT_CYCLES)
        `uvm_fatal("AW_TIMEOUT", "Timed out waiting for AWREADY")
    end
    @(negedge vif.ACLK);
    vif.AWVALID = 1'b0;
  endtask

  task automatic drive_w(bit [31:0] data, bit [3:0] strobe,
                         int unsigned delay_cycles);
    int unsigned cycles;
    repeat (delay_cycles) @(negedge vif.ACLK);
    @(negedge vif.ACLK);
    vif.WDATA = data;
    vif.WSTRB = strobe;
    vif.WVALID = 1'b1;
    cycles = 0;
    forever begin
      @(posedge vif.ACLK);
      if (vif.WREADY === 1'b1) break;
      cycles++;
      if (cycles >= MAX_WAIT_CYCLES)
        `uvm_fatal("W_TIMEOUT", "Timed out waiting for WREADY")
    end
    @(negedge vif.ACLK);
    vif.WVALID = 1'b0;
  endtask

  task automatic drive_write(axi_pwm_item tr);
    int unsigned cycles;
    vif.BREADY = 1'b0;

    // AW and W are issued independently. WVALID can be presented first
    // and remains stable until the DUT accepts the data.
    fork
      drive_aw(tr.addr, tr.aw_delay);
      drive_w(tr.data, tr.strb, tr.w_delay);
    join

    repeat (tr.bready_delay) @(negedge vif.ACLK);
    @(negedge vif.ACLK);
    vif.BREADY = 1'b1;

    cycles = 0;
    forever begin
      @(posedge vif.ACLK);
      if (vif.BVALID === 1'b1) begin
        tr.resp = vif.BRESP;
        break;
      end
      cycles++;
      if (cycles >= MAX_WAIT_CYCLES)
        `uvm_fatal("B_TIMEOUT", "Timed out waiting for BVALID")
    end
    @(negedge vif.ACLK);
    vif.BREADY = 1'b0;
  endtask

  task automatic drive_read(axi_pwm_item tr);
    int unsigned cycles;
    repeat (tr.ar_delay) @(negedge vif.ACLK);
    @(negedge vif.ACLK);
    vif.ARADDR = tr.addr;
    vif.ARVALID = 1'b1;

    cycles = 0;
    forever begin
      @(posedge vif.ACLK);
      if (vif.ARREADY === 1'b1) break;
      cycles++;
      if (cycles >= MAX_WAIT_CYCLES)
        `uvm_fatal("AR_TIMEOUT", "Timed out waiting for ARREADY")
    end
    @(negedge vif.ACLK);
    vif.ARVALID = 1'b0;

    vif.RREADY = 1'b0;
    repeat (tr.rready_delay) @(negedge vif.ACLK);
    @(negedge vif.ACLK);
    vif.RREADY = 1'b1;

    cycles = 0;
    forever begin
      @(posedge vif.ACLK);
      if (vif.RVALID === 1'b1) begin
        tr.read_data = vif.RDATA;
        tr.resp = vif.RRESP;
        break;
      end
      cycles++;
      if (cycles >= MAX_WAIT_CYCLES)
        `uvm_fatal("R_TIMEOUT", "Timed out waiting for RVALID")
    end
    @(negedge vif.ACLK);
    vif.RREADY = 1'b0;
  endtask

  task run_phase(uvm_phase phase);
    axi_pwm_item tr;
    vif.AWVALID = 1'b0;
    vif.WVALID = 1'b0;
    vif.BREADY = 1'b0;
    vif.ARVALID = 1'b0;
    vif.RREADY = 1'b0;

    forever begin
      seq_item_port.get_next_item(tr);
      if (tr.is_write) drive_write(tr);
      else drive_read(tr);
      seq_item_port.item_done();
    end
  endtask
endclass
