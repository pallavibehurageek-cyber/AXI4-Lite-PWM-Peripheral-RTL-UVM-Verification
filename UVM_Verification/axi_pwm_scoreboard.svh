`uvm_analysis_imp_decl(_commit)

class axi_pwm_scoreboard extends uvm_subscriber #(axi_pwm_item);
  `uvm_component_utils(axi_pwm_scoreboard)

  virtual axi_pwm_if vif;
  uvm_analysis_imp_commit #(axi_pwm_item, axi_pwm_scoreboard) commit_export;

  bit model_enable, model_mode, model_overflow;
  bit model_wrap_this_cycle;
  bit model_breathe_dir;
  bit read_snapshot_enable, read_snapshot_mode, read_snapshot_overflow;
  bit [7:0] read_snapshot_duty;
  bit [15:0] read_snapshot_period;
  bit [7:0] model_duty, model_breathe_duty;
  bit [15:0] model_period, model_counter;
  int unsigned checked_reads, checked_writes;
  int unsigned checked_pwm_samples, checked_irq_samples;

  function new(string name = "axi_pwm_scoreboard", uvm_component parent = null);
    super.new(name, parent);
    commit_export = new("commit_export", this);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db #(virtual axi_pwm_if)::get(this, "", "vif", vif))
      `uvm_fatal("NOVIF", "axi_pwm_if was not supplied to axi_pwm_scoreboard")
    reset_model();
  endfunction

  function void reset_model();
    model_enable = 1'b0;
    model_mode = 1'b0;
    model_duty = 8'd128;
    model_period = 16'd100;
    model_overflow = 1'b0;
    model_counter = 16'd0;
    model_breathe_duty = 8'd0;
    model_breathe_dir = 1'b1;
    model_wrap_this_cycle = 1'b0;
    read_snapshot_enable = 1'b0;
    read_snapshot_mode = 1'b0;
    read_snapshot_overflow = 1'b0;
    read_snapshot_duty = 8'd128;
    read_snapshot_period = 16'd100;
  endfunction

  // Called at the monitor's negedge commit event, after the DUT's
  // nonblocking register update and after the counter/breathing model step.
  function void write_commit(axi_pwm_item tr);
    case (tr.addr)
      4'h0: if (tr.strb[0]) begin
        model_enable = tr.data[0];
        model_mode = tr.data[1];
      end
      4'h4: if (tr.strb[0]) model_duty = tr.data[7:0];
      4'h8: begin
        if (tr.strb[0] && tr.data[1])
          model_overflow = model_wrap_this_cycle ? 1'b1 : 1'b0;
      end
      4'hC: begin
        if (tr.strb[0]) model_period[7:0] = tr.data[7:0];
        if (tr.strb[1]) model_period[15:8] = tr.data[15:8];
      end
      default: begin
        // The RTL acknowledges unmapped writes but leaves mapped state unchanged.
        `uvm_info("SB_UNMAPPED_WRITE",
          $sformatf("Ignored unmapped write at 0x%0h", tr.addr), UVM_LOW)
      end
    endcase
  endfunction

  // The normal analysis stream contains response-complete transactions.
  // Architectural register state is updated by write_commit at DUT capture time.
  function void write(axi_pwm_item tr);
    bit [31:0] expected;

    if (tr.resp !== 2'b00)
      `uvm_error("AXI_RESP",
        $sformatf("Expected OKAY response, received %0b at address 0x%0h",
                  tr.resp, tr.addr))

    if (tr.is_write) begin
      checked_writes++;
    end
    else begin
      checked_reads++;
      case (tr.addr)
        4'h0: expected = {30'b0, read_snapshot_mode, read_snapshot_enable};
        4'h4: expected = {24'b0, read_snapshot_duty};
        4'h8: expected = {30'b0, read_snapshot_overflow, read_snapshot_enable};
        4'hC: expected = {16'b0, read_snapshot_period};
        default: expected = 32'd0;
      endcase

      if (tr.read_data !== expected)
        `uvm_error("REG_MISMATCH",
          $sformatf("Read mismatch at 0x%0h: expected 0x%08h, received 0x%08h",
                    tr.addr, expected, tr.read_data))
      else
        `uvm_info("REG_MATCH",
          $sformatf("Readback matched at 0x%0h: 0x%08h",
                    tr.addr, tr.read_data), UVM_LOW)
    end
  endfunction

  task run_phase(uvm_phase phase);
    bit expected_pwm;
    bit wrap_now;
    bit [7:0] active_duty;
    bit [23:0] expected_threshold;

    forever begin
      // The DUT's combinational PWM outputs reflect the state that existed
      // immediately before this rising edge. Check before advancing the model.
      @(posedge vif.ACLK);
      if (!vif.ARESETN)
        reset_model();
      else begin
        active_duty = model_mode ? model_breathe_duty : model_duty;
        expected_threshold = {8'b0, model_period} * {16'b0, active_duty};
        expected_threshold = expected_threshold >> 8;
        expected_pwm = model_enable &&
                       ({8'b0, model_counter} < expected_threshold);

        checked_pwm_samples++;
        if (vif.PWM_OUT !== expected_pwm)
          `uvm_error("PWM_MISMATCH",
            $sformatf("PWM_OUT mismatch: expected %0b got %0b (counter=%0d period=%0d duty=%0d mode=%0b)",
                      expected_pwm, vif.PWM_OUT, model_counter, model_period,
                      active_duty, model_mode))

        checked_irq_samples++;
        if (vif.PWM_IRQ !== model_overflow)
          `uvm_error("IRQ_MISMATCH",
            $sformatf("PWM_IRQ mismatch: expected %0b got %0b",
                      model_overflow, vif.PWM_IRQ))
      end

      // Model the state changes from the just-completed rising edge.
      // Read data was sampled from the old state at that edge, so capture the
      // matching read snapshot before advancing the counter or breathing ramp.
      @(negedge vif.ACLK);
      if (!vif.ARESETN)
        reset_model();
      else begin
        read_snapshot_enable = model_enable;
        read_snapshot_mode = model_mode;
        read_snapshot_overflow = model_overflow;
        read_snapshot_duty = model_duty;
        read_snapshot_period = model_period;

        // pwm_wrap is independent of enable in this RTL. The overflow flag
        // therefore sets whenever the held/current counter equals PERIOD-1,
        // even if software has disabled the PWM output.
        wrap_now = (model_period != 16'd0) &&
                   (model_counter == (model_period - 16'd1));
        model_wrap_this_cycle = wrap_now;
        if (wrap_now)
          model_overflow = 1'b1;

        if (model_enable) begin
          if (wrap_now)
            model_counter = 16'd0;
          else
            model_counter = model_counter + 16'd1;
        end

        if (model_enable && model_mode && wrap_now) begin
          if (model_breathe_dir) begin
            if (model_breathe_duty == 8'd255)
              model_breathe_dir = 1'b0;
            else
              model_breathe_duty = model_breathe_duty + 1'b1;
          end
          else begin
            if (model_breathe_duty == 8'd0)
              model_breathe_dir = 1'b1;
            else
              model_breathe_duty = model_breathe_duty - 1'b1;
          end
        end
      end
    end
  endtask

  function void report_phase(uvm_phase phase);
    super.report_phase(phase);
    `uvm_info("SCOREBOARD_SUMMARY",
      $sformatf("Checked writes=%0d reads=%0d PWM samples=%0d IRQ samples=%0d; CONTROL=%0b MODE=%0b DUTY=%0d PERIOD=%0d BREATHE_DUTY=%0d OVERFLOW=%0b",
                checked_writes, checked_reads, checked_pwm_samples,
                checked_irq_samples, model_enable, model_mode, model_duty,
                model_period, model_breathe_duty, model_overflow), UVM_NONE)
  endfunction
endclass
