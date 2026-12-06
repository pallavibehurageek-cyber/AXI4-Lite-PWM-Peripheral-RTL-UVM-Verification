class axi_pwm_monitor extends uvm_monitor;
  `uvm_component_utils(axi_pwm_monitor)

  virtual axi_pwm_if vif;
  uvm_analysis_port #(axi_pwm_item) analysis_port;

  bit [3:0]  awaddr_q[$];
  bit [31:0] wdata_q[$];
  bit [3:0]  wstrb_q[$];
  bit [3:0]  araddr_q[$];

  function new(string name = "axi_pwm_monitor", uvm_component parent = null);
    super.new(name, parent);
    analysis_port = new("analysis_port", this);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db #(virtual axi_pwm_if)::get(this, "", "vif", vif))
      `uvm_fatal("NOVIF", "axi_pwm_if was not supplied to axi_pwm_monitor")
  endfunction

  task run_phase(uvm_phase phase);
    axi_pwm_item tr;
    forever begin
      @(posedge vif.ACLK);
      if (!vif.ARESETN) begin
        awaddr_q.delete();
        wdata_q.delete();
        wstrb_q.delete();
        araddr_q.delete();
      end
      else begin
        if (vif.AWVALID && vif.AWREADY)
          awaddr_q.push_back(vif.AWADDR);

        if (vif.WVALID && vif.WREADY) begin
          wdata_q.push_back(vif.WDATA);
          wstrb_q.push_back(vif.WSTRB);
        end

        if (vif.BVALID && vif.BREADY) begin
          if (awaddr_q.size() == 0 || wdata_q.size() == 0 || wstrb_q.size() == 0) begin
            `uvm_error("MON_WRITE_PAIR", "Write response observed without a matched AW and W transfer")
          end
          else begin
            tr = axi_pwm_item::type_id::create("monitored_write");
            tr.is_write = 1'b1;
            tr.addr     = awaddr_q.pop_front();
            tr.data     = wdata_q.pop_front();
            tr.strb     = wstrb_q.pop_front();
            tr.resp     = vif.BRESP;
            analysis_port.write(tr);
            `uvm_info("AXI_MON", $sformatf("WRITE addr=0x%0h data=0x%08h strb=0x%h resp=%0b", tr.addr, tr.data, tr.strb, tr.resp), UVM_MEDIUM)
          end
        end

        if (vif.ARVALID && vif.ARREADY)
          araddr_q.push_back(vif.ARADDR);

        if (vif.RVALID && vif.RREADY) begin
          if (araddr_q.size() == 0) begin
            `uvm_error("MON_READ_PAIR", "Read response observed without a matched AR transfer")
          end
          else begin
            tr = axi_pwm_item::type_id::create("monitored_read");
            tr.is_write  = 1'b0;
            tr.addr      = araddr_q.pop_front();
            tr.read_data = vif.RDATA;
            tr.resp      = vif.RRESP;
            analysis_port.write(tr);
            `uvm_info("AXI_MON", $sformatf("READ  addr=0x%0h data=0x%08h resp=%0b", tr.addr, tr.read_data, tr.resp), UVM_MEDIUM)
          end
        end
      end
    end
  endtask
endclass
