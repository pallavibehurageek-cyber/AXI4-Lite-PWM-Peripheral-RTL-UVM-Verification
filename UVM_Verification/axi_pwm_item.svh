class axi_pwm_item extends uvm_sequence_item;
  rand bit is_write;
  rand bit [3:0] addr;
  rand bit [31:0] data;
  rand bit [3:0] strb;
  rand int unsigned aw_delay, w_delay, ar_delay;
  rand int unsigned bready_delay, rready_delay;

  bit [31:0] read_data;
  bit [1:0] resp;
  bit aborted;
  bit concurrent_rw;
  bit aw_before_w;
  bit aw_w_same_cycle;
  int unsigned aw_w_skew;
  int unsigned b_stall_cycles, r_stall_cycles;

  constraint c_legal_register_address {
    addr inside {4'h0, 4'h4, 4'h8, 4'hC};
  }
  constraint c_bounded_delays {
    aw_delay inside {[0:8]};
    w_delay inside {[0:8]};
    ar_delay inside {[0:8]};
    bready_delay inside {[0:8]};
    rready_delay inside {[0:8]};
  }

  `uvm_object_utils_begin(axi_pwm_item)
    `uvm_field_int(is_write, UVM_DEFAULT)
    `uvm_field_int(addr, UVM_HEX)
    `uvm_field_int(data, UVM_HEX)
    `uvm_field_int(strb, UVM_HEX)
    `uvm_field_int(aw_delay, UVM_DEFAULT)
    `uvm_field_int(w_delay, UVM_DEFAULT)
    `uvm_field_int(ar_delay, UVM_DEFAULT)
    `uvm_field_int(bready_delay, UVM_DEFAULT)
    `uvm_field_int(rready_delay, UVM_DEFAULT)
    `uvm_field_int(read_data, UVM_HEX)
    `uvm_field_int(resp, UVM_HEX)
    `uvm_field_int(aborted, UVM_DEFAULT)
    `uvm_field_int(concurrent_rw, UVM_DEFAULT)
    `uvm_field_int(aw_before_w, UVM_DEFAULT)
    `uvm_field_int(aw_w_same_cycle, UVM_DEFAULT)
    `uvm_field_int(aw_w_skew, UVM_DEFAULT)
    `uvm_field_int(b_stall_cycles, UVM_DEFAULT)
    `uvm_field_int(r_stall_cycles, UVM_DEFAULT)
  `uvm_object_utils_end

  function new(string name = "axi_pwm_item");
    super.new(name);
  endfunction
endclass
