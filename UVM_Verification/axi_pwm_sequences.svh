class axi_pwm_base_seq extends uvm_sequence #(axi_pwm_item);
  `uvm_object_utils(axi_pwm_base_seq)
  `uvm_declare_p_sequencer(axi_pwm_sequencer)

  function new(string name = "axi_pwm_base_seq");
    super.new(name);
  endfunction

  task automatic pulse_reset();
    @(negedge p_sequencer.vif.ACLK);
    p_sequencer.vif.ARESETN = 1'b0;
    repeat (3) @(posedge p_sequencer.vif.ACLK);
    @(negedge p_sequencer.vif.ACLK);
    p_sequencer.vif.ARESETN = 1'b1;
    repeat (2) @(posedge p_sequencer.vif.ACLK);
  endtask

  task automatic write_reg(bit [3:0] address, bit [31:0] value,
                           bit [3:0] strobe,
                           int unsigned aw_wait = 0,
                           int unsigned w_wait = 0,
                           int unsigned b_wait = 0);
    axi_pwm_item req = axi_pwm_item::type_id::create("write_req");
    axi_pwm_item rsp;
    start_item(req);
    req.is_write = 1'b1;
    req.addr = address;
    req.data = value;
    req.strb = strobe;
    req.aw_delay = aw_wait;
    req.w_delay = w_wait;
    req.bready_delay = b_wait;
    req.ar_delay = 0;
    req.rready_delay = 0;
    finish_item(req);
    get_response(rsp);
    if (rsp.aborted)
      `uvm_warning("SEQ_ABORT", $sformatf("Write to 0x%0h was aborted by reset", address))
  endtask

  task automatic read_reg(bit [3:0] address,
                          int unsigned ar_wait = 0,
                          int unsigned r_wait = 0);
    axi_pwm_item req = axi_pwm_item::type_id::create("read_req");
    axi_pwm_item rsp;
    start_item(req);
    req.is_write = 1'b0;
    req.addr = address;
    req.data = '0;
    req.strb = '0;
    req.aw_delay = 0;
    req.w_delay = 0;
    req.bready_delay = 0;
    req.ar_delay = ar_wait;
    req.rready_delay = r_wait;
    finish_item(req);
    get_response(rsp);
    if (rsp.aborted)
      `uvm_warning("SEQ_ABORT", $sformatf("Read from 0x%0h was aborted by reset", address))
  endtask
endclass

class axi_pwm_smoke_seq extends axi_pwm_base_seq;
  `uvm_object_utils(axi_pwm_smoke_seq)
  function new(string name = "axi_pwm_smoke_seq"); super.new(name); endfunction
  task body();
    read_reg(4'h0);
    read_reg(4'h4);
    read_reg(4'hC);
    write_reg(4'hC, 32'd64, 4'b0011);
    write_reg(4'h4, 32'd128, 4'b0001);
    write_reg(4'h0, 32'd1, 4'b0001);
    repeat (90) @(posedge p_sequencer.vif.ACLK);
    read_reg(4'h0);
    read_reg(4'h4);
    read_reg(4'hC);
    read_reg(4'h8);
    write_reg(4'h0, 32'd0, 4'b0001);
    write_reg(4'h8, 32'd2, 4'b0001);
    read_reg(4'h8);
    write_reg(4'h0, 32'd2, 4'b0001);
    write_reg(4'h0, 32'd3, 4'b0001);
    repeat (320) @(posedge p_sequencer.vif.ACLK);
    read_reg(4'h0);
    write_reg(4'h0, 32'd0, 4'b0001);
  endtask
endclass

class axi_pwm_channel_skew_seq extends axi_pwm_base_seq;
  `uvm_object_utils(axi_pwm_channel_skew_seq)
  function new(string name = "axi_pwm_channel_skew_seq"); super.new(name); endfunction
  task body();
    write_reg(4'h4, 32'h34, 4'b0001, 0, 4, 1);
    write_reg(4'h4, 32'h56, 4'b0001, 5, 0, 2);
    write_reg(4'h4, 32'h78, 4'b0001, 0, 0, 0);
    read_reg(4'h4);
  endtask
endclass

class axi_pwm_strobe_seq extends axi_pwm_base_seq;
  `uvm_object_utils(axi_pwm_strobe_seq)
  function new(string name = "axi_pwm_strobe_seq"); super.new(name); endfunction
  task body();
    write_reg(4'hC, 32'h1234, 4'b0011);
    write_reg(4'hC, 32'hABCD, 4'b0001);
    read_reg(4'hC);
    write_reg(4'hC, 32'h5678, 4'b0010);
    read_reg(4'hC);
    write_reg(4'hC, 32'hFFFF, 4'b0000);
    read_reg(4'hC);

    write_reg(4'h4, 32'hA5, 4'b0001);
    write_reg(4'h4, 32'h5A, 4'b0000);
    read_reg(4'h4);

    write_reg(4'h0, 32'h1, 4'b0000);
    read_reg(4'h0);
    write_reg(4'h0, 32'h1, 4'b0010); // CONTROL is updated only by lane 0
    read_reg(4'h0);
    write_reg(4'h0, 32'h2, 4'b0001);
    read_reg(4'h0);
    write_reg(4'h0, 32'h0, 4'b0001);

    // Start the STATUS W1C check with a known counter/overflow state.
    pulse_reset();
    // STATUS overflow clear is also restricted to byte lane 0.
    write_reg(4'h8, 32'd2, 4'b0001);
    write_reg(4'hC, 32'd4, 4'b0011);
    write_reg(4'h0, 32'd1, 4'b0001);
    repeat (12) @(posedge p_sequencer.vif.ACLK);
    write_reg(4'h0, 32'd0, 4'b0001);
    read_reg(4'h8);
    write_reg(4'h8, 32'd2, 4'b0010); // lane 1 must not clear overflow
    read_reg(4'h8);
    write_reg(4'h8, 32'd2, 4'b0001);
    read_reg(4'h8);
  endtask
endclass

class axi_pwm_backpressure_seq extends axi_pwm_base_seq;
  `uvm_object_utils(axi_pwm_backpressure_seq)
  function new(string name = "axi_pwm_backpressure_seq"); super.new(name); endfunction
  task body();
    write_reg(4'h4, 32'hC3, 4'b0001, 0, 3, 7);
    read_reg(4'h4, 2, 7);
    write_reg(4'hC, 32'd80, 4'b0011, 4, 0, 5);
    read_reg(4'hC, 0, 5);
  endtask
endclass

class axi_pwm_random_reg_seq extends axi_pwm_base_seq;
  `uvm_object_utils(axi_pwm_random_reg_seq)
  function new(string name = "axi_pwm_random_reg_seq"); super.new(name); endfunction
  task body();
    axi_pwm_item req, rsp;
    repeat (100) begin
      req = axi_pwm_item::type_id::create("random_reg_item");
      start_item(req);
      if (!req.randomize() with {
        is_write dist {1'b1 := 1, 1'b0 := 1};
        addr inside {4'h0, 4'h4, 4'hC};
        if (!is_write) { data == 0; strb == 0; }
        if (is_write && addr == 4'h0) {
          data[0] == 0; data[31:2] == 0;
          strb inside {4'b0000, 4'b0001};
        }
        if (is_write && addr == 4'h4) {
          data inside {[0:255]};
          strb inside {4'b0000, 4'b0001};
        }
        if (is_write && addr == 4'hC) {
          data[15:0] inside {[16'd16:16'd256]};
          data[31:16] == 0;
          strb inside {4'b0000, 4'b0001, 4'b0010, 4'b0011};
        }
      })
        `uvm_fatal("RAND_FAIL", "Could not randomize a legal PWM register transaction")
      finish_item(req);
      get_response(rsp);
      if (rsp.aborted)
        `uvm_fatal("RAND_ABORT", "Random transaction was unexpectedly aborted")
    end
    read_reg(4'h0);
    read_reg(4'h4);
    read_reg(4'hC);
  endtask
endclass

class axi_pwm_boundary_seq extends axi_pwm_base_seq;
  `uvm_object_utils(axi_pwm_boundary_seq)

  function new(string name = "axi_pwm_boundary_seq");
    super.new(name);
  endfunction

  task body();
    int unsigned pwm_high_count;

    // The DUT holds the PWM counter while disabled. Reset makes boundary
    // samples deterministic regardless of earlier sequences in the regression.
    pulse_reset();
    write_reg(4'h0, 32'd0, 4'b0001);
    write_reg(4'hC, 32'h0000_FFFF, 4'b0011);
    read_reg(4'hC);

    write_reg(4'hC, 32'd32, 4'b0011);
    write_reg(4'h4, 32'd0, 4'b0001);
    write_reg(4'h0, 32'd1, 4'b0001);

    pwm_high_count = 0;
    repeat (32) begin
      @(posedge p_sequencer.vif.ACLK);
      if (p_sequencer.vif.PWM_OUT !== 1'b0)
        `uvm_error("PWM_DUTY_ZERO_SAMPLE", "PWM_OUT was not known-low at duty=0")
      if (p_sequencer.vif.PWM_OUT === 1'b1)
        pwm_high_count++;
    end
    if (pwm_high_count != 0)
      `uvm_error("PWM_DUTY_ZERO",
        $sformatf("Expected PWM_OUT low for duty=0, observed %0d high samples",
                  pwm_high_count))

    write_reg(4'h4, 32'd255, 4'b0001);
    pwm_high_count = 0;
    repeat (32) begin
      @(posedge p_sequencer.vif.ACLK);
      if (p_sequencer.vif.PWM_OUT === 1'b1)
        pwm_high_count++;
    end
    if (pwm_high_count < 28)
      `uvm_error("PWM_DUTY_MAX",
        $sformatf("Expected near-full-scale PWM for duty=255, observed %0d high samples",
                  pwm_high_count))

    write_reg(4'h0, 32'd0, 4'b0001);
    if (p_sequencer.vif.PWM_IRQ !== 1'b1)
      `uvm_error("PWM_IRQ_ASSERT", "PWM_IRQ did not assert after overflow")
    read_reg(4'h8);
    write_reg(4'h8, 32'd2, 4'b0001);
    if (p_sequencer.vif.PWM_IRQ !== 1'b0)
      `uvm_error("PWM_IRQ_CLEAR", "PWM_IRQ did not clear after STATUS W1C")
    read_reg(4'h8);
  endtask
endclass

class axi_pwm_concurrent_write_stream_seq extends axi_pwm_base_seq;
  `uvm_object_utils(axi_pwm_concurrent_write_stream_seq)
  function new(string name = "axi_pwm_concurrent_write_stream_seq");
    super.new(name);
  endfunction
  task body();
    for (int unsigned i = 0; i < 10; i++)
      write_reg(4'h4, (i * 8'h17) & 32'h0000_00FF, 4'b0001,
                i % 3, (i + 1) % 4, 0);
  endtask
endclass

class axi_pwm_concurrent_read_stream_seq extends axi_pwm_base_seq;
  `uvm_object_utils(axi_pwm_concurrent_read_stream_seq)
  function new(string name = "axi_pwm_concurrent_read_stream_seq");
    super.new(name);
  endfunction
  task body();
    repeat (14) begin
      read_reg(4'h4, 0, 0);
      read_reg(4'hC, 0, 1);
      read_reg(4'h8, 1, 0);
    end
  endtask
endclass

class axi_pwm_concurrent_rw_seq extends axi_pwm_base_seq;
  `uvm_object_utils(axi_pwm_concurrent_rw_seq)
  function new(string name = "axi_pwm_concurrent_rw_seq");
    super.new(name);
  endfunction

  task body();
    axi_pwm_concurrent_write_stream_seq write_seq;
    axi_pwm_concurrent_read_stream_seq read_seq;
    write_seq = axi_pwm_concurrent_write_stream_seq::type_id::create("write_seq");
    read_seq = axi_pwm_concurrent_read_stream_seq::type_id::create("read_seq");
    fork
      write_seq.start(p_sequencer);
      read_seq.start(p_sequencer);
    join
  endtask
endclass

class axi_pwm_reset_inflight_seq extends axi_pwm_base_seq;
  `uvm_object_utils(axi_pwm_reset_inflight_seq)
  function new(string name = "axi_pwm_reset_inflight_seq");
    super.new(name);
  endfunction

  task body();
    axi_pwm_item req, rsp;

    // Abort a write while its response is pending.
    fork
      begin
        req = axi_pwm_item::type_id::create("reset_interrupted_write");
        start_item(req);
        req.is_write = 1'b1;
        req.addr = 4'h4;
        req.data = 32'h0000_005A;
        req.strb = 4'b0001;
        req.aw_delay = 0;
        req.w_delay = 0;
        req.bready_delay = 30;
        req.ar_delay = 0;
        req.rready_delay = 0;
        finish_item(req);
        get_response(rsp);
        if (!rsp.aborted)
          `uvm_error("RESET_ABORT", "Write was not marked aborted after reset")
      end
      begin
        wait (p_sequencer.vif.BVALID === 1'b1 &&
              p_sequencer.vif.BREADY === 1'b0);
        @(negedge p_sequencer.vif.ACLK);
        p_sequencer.vif.ARESETN = 1'b0;
        repeat (3) @(posedge p_sequencer.vif.ACLK);
        @(negedge p_sequencer.vif.ACLK);
        p_sequencer.vif.ARESETN = 1'b1;
      end
    join

    // Abort a read while RVALID is pending and RREADY is held low.
    fork
      begin
        req = axi_pwm_item::type_id::create("reset_interrupted_read");
        start_item(req);
        req.is_write = 1'b0;
        req.addr = 4'h4;
        req.data = '0;
        req.strb = '0;
        req.aw_delay = 0;
        req.w_delay = 0;
        req.bready_delay = 0;
        req.ar_delay = 0;
        req.rready_delay = 30;
        finish_item(req);
        get_response(rsp);
        if (!rsp.aborted)
          `uvm_error("RESET_ABORT", "Read was not marked aborted after reset")
      end
      begin
        wait (p_sequencer.vif.RVALID === 1'b1 &&
              p_sequencer.vif.RREADY === 1'b0);
        @(negedge p_sequencer.vif.ACLK);
        p_sequencer.vif.ARESETN = 1'b0;
        repeat (3) @(posedge p_sequencer.vif.ACLK);
        @(negedge p_sequencer.vif.ACLK);
        p_sequencer.vif.ARESETN = 1'b1;
      end
    join
  endtask
endclass

class axi_pwm_unmapped_seq extends axi_pwm_base_seq;
  `uvm_object_utils(axi_pwm_unmapped_seq)
  function new(string name = "axi_pwm_unmapped_seq");
    super.new(name);
  endfunction

  task body();
    write_reg(4'h4, 32'h0000_00A5, 4'b0001);
    write_reg(4'h1, 32'hDEAD_BEEF, 4'b1111);
    read_reg(4'h1);
    read_reg(4'h4);
  endtask
endclass

class axi_pwm_ral_seq extends uvm_sequence;
  `uvm_object_utils(axi_pwm_ral_seq)
  axi_pwm_reg_block reg_model;
  function new(string name = "axi_pwm_ral_seq"); super.new(name); endfunction
  task body();
    uvm_status_e status;
    uvm_reg_data_t readback;
    if (reg_model == null)
      `uvm_fatal("RAL_SEQ", "Register model handle was not assigned")

    reg_model.control_reg.write(status, 32'h0);
    if (status != UVM_IS_OK) `uvm_error("RAL_WRITE", "CONTROL write failed")
    reg_model.period_reg.write(status, 32'd48);
    if (status != UVM_IS_OK) `uvm_error("RAL_WRITE", "PERIOD write failed")
    reg_model.duty_reg.write(status, 32'd96);
    if (status != UVM_IS_OK) `uvm_error("RAL_WRITE", "DUTY write failed")

    reg_model.duty_reg.read(status, readback);
    if (status != UVM_IS_OK || readback[7:0] != 8'd96)
      `uvm_error("RAL_READ", "DUTY RAL readback mismatch")
    reg_model.period_reg.read(status, readback);
    if (status != UVM_IS_OK || readback[15:0] != 16'd48)
      `uvm_error("RAL_READ", "PERIOD RAL readback mismatch")
  endtask
endclass
