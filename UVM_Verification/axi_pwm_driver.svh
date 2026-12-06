class axi_pwm_driver extends uvm_driver #(axi_pwm_item);
  `uvm_component_utils(axi_pwm_driver)

  virtual axi_pwm_if vif;
  localparam int unsigned MAX_WAIT_CYCLES = 1000;
  mailbox #(axi_pwm_item) write_mbox;
  mailbox #(axi_pwm_item) read_mbox;
  mailbox #(axi_pwm_item) response_mbox;

  function new(string name = "axi_pwm_driver", uvm_component parent = null);
    super.new(name, parent);
    write_mbox = new();
    read_mbox = new();
    response_mbox = new();
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db #(virtual axi_pwm_if)::get(this, "", "vif", vif))
      `uvm_fatal("NOVIF", "axi_pwm_if was not supplied to axi_pwm_driver")
  endfunction

  task automatic drive_aw(bit [3:0] address, int unsigned delay_cycles,
                          output bit aborted);
    int unsigned cycles;
    aborted = 1'b0;
    for (int unsigned i = 0; i < delay_cycles; i++) begin
      @(negedge vif.ACLK);
      if (vif.ARESETN !== 1'b1) begin aborted = 1'b1; return; end
    end
    @(negedge vif.ACLK);
    if (vif.ARESETN !== 1'b1) begin aborted = 1'b1; return; end
    vif.AWADDR = address;
    vif.AWVALID = 1'b1;
    cycles = 0;
    forever begin
      @(posedge vif.ACLK);
      if (vif.ARESETN !== 1'b1) begin aborted = 1'b1; return; end
      if (vif.AWREADY === 1'b1) break;
      cycles++;
      if (cycles >= MAX_WAIT_CYCLES)
        `uvm_fatal("AW_TIMEOUT", "Timed out waiting for AWREADY")
    end
    @(negedge vif.ACLK);
    vif.AWVALID = 1'b0;
  endtask

  task automatic drive_w(bit [31:0] data, bit [3:0] strobe,
                         int unsigned delay_cycles, output bit aborted);
    int unsigned cycles;
    aborted = 1'b0;
    for (int unsigned i = 0; i < delay_cycles; i++) begin
      @(negedge vif.ACLK);
      if (vif.ARESETN !== 1'b1) begin aborted = 1'b1; return; end
    end
    @(negedge vif.ACLK);
    if (vif.ARESETN !== 1'b1) begin aborted = 1'b1; return; end
    vif.WDATA = data;
    vif.WSTRB = strobe;
    vif.WVALID = 1'b1;
    cycles = 0;
    forever begin
      @(posedge vif.ACLK);
      if (vif.ARESETN !== 1'b1) begin aborted = 1'b1; return; end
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
    bit aw_aborted, w_aborted;
    vif.BREADY = 1'b0;

    fork
      drive_aw(tr.addr, tr.aw_delay, aw_aborted);
      drive_w(tr.data, tr.strb, tr.w_delay, w_aborted);
    join

    if (aw_aborted || w_aborted || vif.ARESETN !== 1'b1) begin
      @(negedge vif.ACLK);
      vif.AWVALID = 1'b0;
      vif.WVALID = 1'b0;
      vif.BREADY = 1'b0;
      tr.aborted = 1'b1;
      tr.resp = 2'b10;
      return;
    end

    for (int unsigned i = 0; i < tr.bready_delay; i++) begin
      @(negedge vif.ACLK);
      if (vif.ARESETN !== 1'b1) begin
        vif.BREADY = 1'b0;
        tr.aborted = 1'b1;
        tr.resp = 2'b10;
        return;
      end
    end
    // The AW/W workers return on the first falling edge after the
    // external W handshake. Assert BREADY here for zero-delay acceptance;
    // each configured delay adds one full falling-edge interval.
    if (vif.ARESETN !== 1'b1) begin
      tr.aborted = 1'b1;
      tr.resp = 2'b10;
      return;
    end
    vif.BREADY = 1'b1;

    cycles = 0;
    forever begin
      @(posedge vif.ACLK);
      if (vif.ARESETN !== 1'b1) begin
        tr.aborted = 1'b1;
        tr.resp = 2'b10;
        break;
      end
      if (vif.BVALID === 1'b1 && vif.BREADY === 1'b1) begin
        tr.resp = vif.BRESP;
        break;
      end
      cycles++;
      if (cycles >= MAX_WAIT_CYCLES)
        `uvm_fatal("B_TIMEOUT", "Timed out waiting for BVALID/BREADY handshake")
    end
    @(negedge vif.ACLK);
    vif.BREADY = 1'b0;
  endtask

  task automatic drive_read(axi_pwm_item tr);
    int unsigned cycles;
    for (int unsigned i = 0; i < tr.ar_delay; i++) begin
      @(negedge vif.ACLK);
      if (vif.ARESETN !== 1'b1) begin
        tr.aborted = 1'b1;
        tr.resp = 2'b10;
        return;
      end
    end
    @(negedge vif.ACLK);
    if (vif.ARESETN !== 1'b1) begin
      tr.aborted = 1'b1;
      tr.resp = 2'b10;
      return;
    end
    vif.ARADDR = tr.addr;
    vif.ARVALID = 1'b1;

    cycles = 0;
    forever begin
      @(posedge vif.ACLK);
      if (vif.ARESETN !== 1'b1) begin
        tr.aborted = 1'b1;
        tr.resp = 2'b10;
        vif.ARVALID = 1'b0;
        return;
      end
      if (vif.ARREADY === 1'b1) break;
      cycles++;
      if (cycles >= MAX_WAIT_CYCLES)
        `uvm_fatal("AR_TIMEOUT", "Timed out waiting for ARREADY")
    end
    @(negedge vif.ACLK);
    vif.ARVALID = 1'b0;

    vif.RREADY = 1'b0;
    for (int unsigned i = 0; i < tr.rready_delay; i++) begin
      @(negedge vif.ACLK);
      if (vif.ARESETN !== 1'b1) begin
        vif.RREADY = 1'b0;
        tr.aborted = 1'b1;
        tr.resp = 2'b10;
        return;
      end
    end
    // ARVALID was deasserted on the falling edge immediately after the
    // address handshake. A zero delay must not insert another wait cycle.
    if (vif.ARESETN !== 1'b1) begin
      tr.aborted = 1'b1;
      tr.resp = 2'b10;
      return;
    end
    vif.RREADY = 1'b1;

    cycles = 0;
    forever begin
      @(posedge vif.ACLK);
      if (vif.ARESETN !== 1'b1) begin
        tr.aborted = 1'b1;
        tr.resp = 2'b10;
        break;
      end
      if (vif.RVALID === 1'b1 && vif.RREADY === 1'b1) begin
        tr.read_data = vif.RDATA;
        tr.resp = vif.RRESP;
        break;
      end
      cycles++;
      if (cycles >= MAX_WAIT_CYCLES)
        `uvm_fatal("R_TIMEOUT", "Timed out waiting for RVALID/RREADY handshake")
    end
    @(negedge vif.ACLK);
    vif.RREADY = 1'b0;
  endtask

  task automatic collect_items();
    axi_pwm_item req;
    forever begin
      seq_item_port.get(req);
      if (req.is_write)
        write_mbox.put(req);
      else
        read_mbox.put(req);
    end
  endtask

  task automatic write_worker();
    axi_pwm_item req, rsp;
    forever begin
      write_mbox.get(req);
      rsp = axi_pwm_item::type_id::create("write_response");
      rsp.copy(req);
      rsp.set_id_info(req);
      rsp.aborted = 1'b0;
      drive_write(rsp);
      response_mbox.put(rsp);
    end
  endtask

  task automatic read_worker();
    axi_pwm_item req, rsp;
    forever begin
      read_mbox.get(req);
      rsp = axi_pwm_item::type_id::create("read_response");
      rsp.copy(req);
      rsp.set_id_info(req);
      rsp.aborted = 1'b0;
      drive_read(rsp);
      response_mbox.put(rsp);
    end
  endtask

  task automatic response_worker();
    axi_pwm_item rsp;
    forever begin
      response_mbox.get(rsp);
      seq_item_port.put(rsp);
    end
  endtask

  task run_phase(uvm_phase phase);
    vif.AWVALID = 1'b0;
    vif.WVALID = 1'b0;
    vif.BREADY = 1'b0;
    vif.ARVALID = 1'b0;
    vif.RREADY = 1'b0;
    fork
      collect_items();
      write_worker();
      read_worker();
      response_worker();
    join
  endtask
endclass
