class axi_pwm_monitor extends uvm_monitor;
  `uvm_component_utils(axi_pwm_monitor)

  virtual axi_pwm_if vif;
  uvm_analysis_port #(axi_pwm_item) analysis_port;

  bit [3:0] awaddr_q[$];
  bit [31:0] wdata_q[$];
  bit [3:0] wstrb_q[$];
  bit [3:0] araddr_q[$];
  int unsigned aw_cycle_q[$], w_cycle_q[$], ar_cycle_q[$];
  int unsigned cycle_count, b_stall_count, r_stall_count;
  bit aw_offer_seen, w_offer_seen;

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
    bit [3:0] awaddr, wstrb;
    bit [31:0] wdata;
    int unsigned aw_cycle, w_cycle, ar_cycle;

    cycle_count = 0;
    b_stall_count = 0;
    r_stall_count = 0;
    aw_offer_seen = 1'b0;
    w_offer_seen = 1'b0;

    forever begin
      @(posedge vif.ACLK);
      if (!vif.ARESETN) begin
        awaddr_q.delete();
        wdata_q.delete();
        wstrb_q.delete();
        araddr_q.delete();
        aw_cycle_q.delete();
        w_cycle_q.delete();
        ar_cycle_q.delete();
        b_stall_count = 0;
        r_stall_count = 0;
        aw_offer_seen = 1'b0;
        w_offer_seen = 1'b0;
        cycle_count = 0;
      end
      else begin
        // Record when each VALID is first presented, not merely when READY
        // eventually accepts it. This distinguishes AW-first from W-first.
        if (vif.AWVALID === 1'b1 && !aw_offer_seen) begin
          aw_cycle_q.push_back(cycle_count);
          aw_offer_seen = 1'b1;
        end
        if (vif.WVALID === 1'b1 && !w_offer_seen) begin
          w_cycle_q.push_back(cycle_count);
          w_offer_seen = 1'b1;
        end
        if (vif.AWVALID === 1'b1 && vif.AWREADY === 1'b1) begin
          awaddr_q.push_back(vif.AWADDR);
          aw_offer_seen = 1'b0;
        end
        if (vif.WVALID === 1'b1 && vif.WREADY === 1'b1) begin
          wdata_q.push_back(vif.WDATA);
          wstrb_q.push_back(vif.WSTRB);
          w_offer_seen = 1'b0;
        end
        if (vif.BVALID === 1'b1 && vif.BREADY === 1'b0)
          b_stall_count++;

        if (vif.BVALID === 1'b1 && vif.BREADY === 1'b1) begin
          if (awaddr_q.size() == 0 || wdata_q.size() == 0 ||
              wstrb_q.size() == 0 || aw_cycle_q.size() == 0 ||
              w_cycle_q.size() == 0) begin
            `uvm_error("MON_WRITE_PAIR",
              "B handshake without matched AW and W transfers")
          end
          else begin
            awaddr = awaddr_q.pop_front();
            wdata = wdata_q.pop_front();
            wstrb = wstrb_q.pop_front();
            aw_cycle = aw_cycle_q.pop_front();
            w_cycle = w_cycle_q.pop_front();

            tr = axi_pwm_item::type_id::create("monitored_write");
            tr.is_write = 1'b1;
            tr.addr = awaddr;
            tr.data = wdata;
            tr.strb = wstrb;
            tr.resp = vif.BRESP;
            tr.aw_before_w = (aw_cycle <= w_cycle);
            tr.aw_w_same_cycle = (aw_cycle == w_cycle);
            tr.aw_w_skew = (aw_cycle >= w_cycle) ?
                           (aw_cycle - w_cycle) : (w_cycle - aw_cycle);
            tr.b_stall_cycles = b_stall_count;
            b_stall_count = 0;
            analysis_port.write(tr);
            `uvm_info("AXI_MON",
              $sformatf("WRITE addr=0x%0h data=0x%08h strb=0x%h resp=%0b AW/W-skew=%0d B-stall=%0d",
                        tr.addr, tr.data, tr.strb, tr.resp,
                        tr.aw_w_skew, tr.b_stall_cycles), UVM_MEDIUM)
          end
        end

        if (vif.ARVALID === 1'b1 && vif.ARREADY === 1'b1) begin
          araddr_q.push_back(vif.ARADDR);
          ar_cycle_q.push_back(cycle_count);
        end
        if (vif.RVALID === 1'b1 && vif.RREADY === 1'b0)
          r_stall_count++;

        if (vif.RVALID === 1'b1 && vif.RREADY === 1'b1) begin
          if (araddr_q.size() == 0 || ar_cycle_q.size() == 0) begin
            `uvm_error("MON_READ_PAIR", "R handshake without matched AR transfer")
          end
          else begin
            tr = axi_pwm_item::type_id::create("monitored_read");
            tr.is_write = 1'b0;
            tr.addr = araddr_q.pop_front();
            ar_cycle = ar_cycle_q.pop_front();
            tr.read_data = vif.RDATA;
            tr.resp = vif.RRESP;
            tr.r_stall_cycles = r_stall_count;
            r_stall_count = 0;
            analysis_port.write(tr);
            `uvm_info("AXI_MON",
              $sformatf("READ addr=0x%0h data=0x%08h resp=%0b R-stall=%0d",
                        tr.addr, tr.read_data, tr.resp, tr.r_stall_cycles), UVM_MEDIUM)
          end
        end
        cycle_count++;
      end
    end
  endtask
endclass
