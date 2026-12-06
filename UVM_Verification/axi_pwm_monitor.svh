class axi_pwm_monitor extends uvm_monitor;
  `uvm_component_utils(axi_pwm_monitor)

  virtual axi_pwm_if vif;
  uvm_analysis_port #(axi_pwm_item) analysis_port;
  uvm_analysis_port #(axi_pwm_item) ral_analysis_port;
  uvm_analysis_port #(axi_pwm_item) write_commit_port;

  bit [3:0] awaddr_q[$];
  bit [3:0] araddr_q[$];
  bit ar_concurrent_q[$];
  int unsigned aw_cycle_q[$], w_cycle_q[$];
  axi_pwm_item pending_write_q[$];
  axi_pwm_item write_commit_q[$];

  int unsigned cycle_count, b_stall_count, r_stall_count;
  bit aw_offer_seen, w_offer_seen;

  function new(string name = "axi_pwm_monitor", uvm_component parent = null);
    super.new(name, parent);
    analysis_port = new("analysis_port", this);
    ral_analysis_port = new("ral_analysis_port", this);
    write_commit_port = new("write_commit_port", this);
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
    int unsigned aw_cycle, w_cycle;
    bit overlap_now;

    cycle_count = 0;
    b_stall_count = 0;
    r_stall_count = 0;
    aw_offer_seen = 1'b0;
    w_offer_seen = 1'b0;

    forever begin
      @(posedge vif.ACLK);
      if (!vif.ARESETN) begin
        awaddr_q.delete();
        araddr_q.delete();
        ar_concurrent_q.delete();
        aw_cycle_q.delete();
        w_cycle_q.delete();
        pending_write_q.delete();
        write_commit_q.delete();
        b_stall_count = 0;
        r_stall_count = 0;
        aw_offer_seen = 1'b0;
        w_offer_seen = 1'b0;
        cycle_count = 0;
      end
      else begin
        // Capture first VALID presentation for AW/W ordering coverage.
        if (vif.AWVALID === 1'b1 && !aw_offer_seen) begin
          aw_cycle_q.push_back(cycle_count);
          aw_offer_seen = 1'b1;
        end
        if (vif.WVALID === 1'b1 && !w_offer_seen) begin
          w_cycle_q.push_back(cycle_count);
          w_offer_seen = 1'b1;
        end

        // The current RTL latches AWADDR on the cycle it raises AWREADY.
        // Queue the externally accepted address before looking for W data,
        // allowing AW and W to be presented in either order.
        if (vif.AWVALID === 1'b1 && vif.AWREADY === 1'b1) begin
          awaddr_q.push_back(vif.AWADDR);
          aw_offer_seen = 1'b0;
        end

        // This DUT captures WDATA on the first WVALID cycle after AW has
        // entered its W_DATA state; WREADY is raised by that same sequential
        // block and is visible to the master on the following clock. Publish
        // this architectural update at the following negedge so the cycle
        // model sees the new register state before the next PWM counter edge.
        if (vif.WVALID === 1'b1 && awaddr_q.size() != 0) begin
          if (aw_cycle_q.size() == 0 || w_cycle_q.size() == 0) begin
            `uvm_error("MON_WRITE_META", "Missing AW/W presentation timestamp")
          end
          else begin
            awaddr = awaddr_q.pop_front();
            aw_cycle = aw_cycle_q.pop_front();
            w_cycle = w_cycle_q.pop_front();
            wdata = vif.WDATA;
            wstrb = vif.WSTRB;

            tr = axi_pwm_item::type_id::create("write_capture");
            tr.is_write = 1'b1;
            tr.addr = awaddr;
            tr.data = wdata;
            tr.strb = wstrb;
            tr.resp = 2'b00;
            tr.aw_before_w = (aw_cycle <= w_cycle);
            tr.aw_w_same_cycle = (aw_cycle == w_cycle);
            tr.aw_w_skew = (aw_cycle >= w_cycle) ?
                           (aw_cycle - w_cycle) : (w_cycle - aw_cycle);
            tr.concurrent_rw = (araddr_q.size() != 0 ||
                                vif.ARVALID === 1'b1 || vif.RVALID === 1'b1);
            if (ar_concurrent_q.size() != 0)
              ar_concurrent_q[0] = 1'b1;

            pending_write_q.push_back(tr);
            write_commit_q.push_back(tr);
          end
        end

        // WVALID can remain asserted until the visible WREADY handshake.
        // Keep its original presentation timestamp until that handshake.
        if (vif.WVALID === 1'b1 && vif.WREADY === 1'b1)
          w_offer_seen = 1'b0;

        if (vif.BVALID === 1'b1 && vif.BREADY === 1'b0)
          b_stall_count++;

        if (vif.BVALID === 1'b1 && vif.BREADY === 1'b1) begin
          if (pending_write_q.size() == 0) begin
            `uvm_error("MON_WRITE_PAIR",
              "B handshake without a previously captured write")
          end
          else begin
            tr = pending_write_q.pop_front();
            tr.resp = vif.BRESP;
            tr.b_stall_cycles = b_stall_count;
            b_stall_count = 0;
            analysis_port.write(tr);
            if (tr.addr inside {4'h0, 4'h4, 4'h8, 4'hC})
              ral_analysis_port.write(tr);
            `uvm_info("AXI_MON",
              $sformatf("WRITE addr=0x%0h data=0x%08h strb=0x%h resp=%0b AW/W-skew=%0d B-stall=%0d overlap=%0b",
                        tr.addr, tr.data, tr.strb, tr.resp,
                        tr.aw_w_skew, tr.b_stall_cycles, tr.concurrent_rw),
              UVM_MEDIUM)
          end
        end

        if (vif.ARVALID === 1'b1 && vif.ARREADY === 1'b1) begin
          overlap_now = (awaddr_q.size() != 0 ||
                         pending_write_q.size() != 0 ||
                         vif.AWVALID === 1'b1 ||
                         vif.WVALID === 1'b1 ||
                         vif.BVALID === 1'b1);
          araddr_q.push_back(vif.ARADDR);
          ar_concurrent_q.push_back(overlap_now);
          if (overlap_now) begin
            foreach (pending_write_q[i])
              pending_write_q[i].concurrent_rw = 1'b1;
          end
        end

        if (vif.RVALID === 1'b1 && vif.RREADY === 1'b0)
          r_stall_count++;

        if (vif.RVALID === 1'b1 && vif.RREADY === 1'b1) begin
          if (araddr_q.size() == 0 || ar_concurrent_q.size() == 0) begin
            `uvm_error("MON_READ_PAIR", "R handshake without matched AR transfer")
          end
          else begin
            tr = axi_pwm_item::type_id::create("monitored_read");
            tr.is_write = 1'b0;
            tr.addr = araddr_q.pop_front();
            tr.concurrent_rw = ar_concurrent_q.pop_front();
            if (pending_write_q.size() != 0) begin
              tr.concurrent_rw = 1'b1;
              foreach (pending_write_q[i])
                pending_write_q[i].concurrent_rw = 1'b1;
            end
            tr.read_data = vif.RDATA;
            tr.resp = vif.RRESP;
            tr.r_stall_cycles = r_stall_count;
            r_stall_count = 0;
            analysis_port.write(tr);
            if (tr.addr inside {4'h0, 4'h4, 4'h8, 4'hC})
              ral_analysis_port.write(tr);
            `uvm_info("AXI_MON",
              $sformatf("READ addr=0x%0h data=0x%08h resp=%0b R-stall=%0d overlap=%0b",
                        tr.addr, tr.read_data, tr.resp,
                        tr.r_stall_cycles, tr.concurrent_rw), UVM_MEDIUM)
          end
        end
        cycle_count++;
      end

      // Let the scoreboard advance the old-state counter model first at
      // this falling edge. Then apply this edge's register write, matching
      // the DUT's nonblocking update ordering before the next rising edge.
      @(negedge vif.ACLK);
      #1ps;
      if (vif.ARESETN === 1'b1) begin
        while (write_commit_q.size() != 0) begin
          tr = write_commit_q.pop_front();
          write_commit_port.write(tr);
        end
      end
      else begin
        write_commit_q.delete();
      end
    end
  endtask
endclass
