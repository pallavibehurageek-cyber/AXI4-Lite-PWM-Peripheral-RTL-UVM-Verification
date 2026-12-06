class axi_pwm_driver extends uvm_driver #(axi_pwm_item);
  `uvm_component_utils(axi_pwm_driver)

  virtual axi_pwm_if vif;
  localparam int MAX_WAIT_CYCLES = 200;

  function new(string name = "axi_pwm_driver", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db #(virtual axi_pwm_if)::get(this, "", "vif", vif))
      `uvm_fatal("NOVIF", "axi_pwm_if was not supplied to axi_pwm_driver")
  endfunction

  task automatic wait_for_awready();
    int cycles;
    cycles = 0;
    while (vif.AWREADY !== 1'b1 && cycles < MAX_WAIT_CYCLES) begin
      @(posedge vif.ACLK);
      cycles++;
    end
    if (vif.AWREADY !== 1'b1)
      `uvm_fatal("AW_TIMEOUT", "Timed out waiting for AXI4-Lite AWREADY")
  endtask

  task automatic wait_for_wready();
    int cycles;
    cycles = 0;
    while (vif.WREADY !== 1'b1 && cycles < MAX_WAIT_CYCLES) begin
      @(posedge vif.ACLK);
      cycles++;
    end
    if (vif.WREADY !== 1'b1)
      `uvm_fatal("W_TIMEOUT", "Timed out waiting for AXI4-Lite WREADY")
  endtask

  task automatic wait_for_bvalid();
    int cycles;
    cycles = 0;
    while (vif.BVALID !== 1'b1 && cycles < MAX_WAIT_CYCLES) begin
      @(posedge vif.ACLK);
      cycles++;
    end
    if (vif.BVALID !== 1'b1)
      `uvm_fatal("B_TIMEOUT", "Timed out waiting for AXI4-Lite BVALID")
  endtask

  task automatic wait_for_arready();
    int cycles;
    cycles = 0;
    while (vif.ARREADY !== 1'b1 && cycles < MAX_WAIT_CYCLES) begin
      @(posedge vif.ACLK);
      cycles++;
    end
    if (vif.ARREADY !== 1'b1)
      `uvm_fatal("AR_TIMEOUT", "Timed out waiting for AXI4-Lite ARREADY")
  endtask

  task automatic wait_for_rvalid();
    int cycles;
    cycles = 0;
    while (vif.RVALID !== 1'b1 && cycles < MAX_WAIT_CYCLES) begin
      @(posedge vif.ACLK);
      cycles++;
    end
    if (vif.RVALID !== 1'b1)
      `uvm_fatal("R_TIMEOUT", "Timed out waiting for AXI4-Lite RVALID")
  endtask

  task automatic drive_write(axi_pwm_item tr);
    @(negedge vif.ACLK);
    vif.AWADDR  = tr.addr;
    vif.AWVALID = 1'b1;
    wait_for_awready();
    @(negedge vif.ACLK);
    vif.AWVALID = 1'b0;

    vif.WDATA  = tr.data;
    vif.WSTRB  = tr.strb;
    vif.WVALID = 1'b1;
    wait_for_wready();
    @(negedge vif.ACLK);
    vif.WVALID = 1'b0;

    vif.BREADY = 1'b1;
    wait_for_bvalid();
    tr.resp = vif.BRESP;
    @(negedge vif.ACLK);
    vif.BREADY = 1'b0;
  endtask

  task automatic drive_read(axi_pwm_item tr);
    @(negedge vif.ACLK);
    vif.ARADDR  = tr.addr;
    vif.ARVALID = 1'b1;
    wait_for_arready();
    @(negedge vif.ACLK);
    vif.ARVALID = 1'b0;

    vif.RREADY = 1'b1;
    wait_for_rvalid();
    tr.read_data = vif.RDATA;
    tr.resp      = vif.RRESP;
    @(negedge vif.ACLK);
    vif.RREADY = 1'b0;
  endtask

  task run_phase(uvm_phase phase);
    axi_pwm_item tr;
    vif.AWVALID = 1'b0;
    vif.WVALID  = 1'b0;
    vif.BREADY  = 1'b0;
    vif.ARVALID = 1'b0;
    vif.RREADY  = 1'b0;

    forever begin
      seq_item_port.get_next_item(tr);
      if (tr.is_write)
        drive_write(tr);
      else
        drive_read(tr);
      seq_item_port.item_done();
    end
  endtask
endclass
