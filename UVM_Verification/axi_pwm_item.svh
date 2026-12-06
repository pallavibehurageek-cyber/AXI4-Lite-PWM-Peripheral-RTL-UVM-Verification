class axi_pwm_item extends uvm_sequence_item;
  rand bit        is_write;
  rand bit [3:0]  addr;
  rand bit [31:0] data;
  rand bit [3:0]  strb;

  bit [31:0] read_data;
  bit [1:0]  resp;

  constraint c_legal_registers {
    addr inside {4'h0, 4'h4, 4'h8, 4'hC};
  }

  `uvm_object_utils_begin(axi_pwm_item)
    `uvm_field_int(is_write, UVM_DEFAULT)
    `uvm_field_int(addr,     UVM_HEX)
    `uvm_field_int(data,     UVM_HEX)
    `uvm_field_int(strb,     UVM_HEX)
    `uvm_field_int(read_data,UVM_HEX)
    `uvm_field_int(resp,     UVM_HEX)
  `uvm_object_utils_end

  function new(string name = "axi_pwm_item");
    super.new(name);
  endfunction
endclass
