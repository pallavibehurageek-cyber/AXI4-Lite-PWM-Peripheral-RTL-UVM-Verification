class axi_pwm_reg_adapter extends uvm_reg_adapter;
  `uvm_object_utils(axi_pwm_reg_adapter)

  function new(string name = "axi_pwm_reg_adapter");
    super.new(name);
    supports_byte_enable = 1;
    provides_responses = 1;
  endfunction

  function uvm_sequence_item reg2bus(const ref uvm_reg_bus_op rw);
    axi_pwm_item tr;
    tr = axi_pwm_item::type_id::create("ral_bus_item");
    tr.is_write = (rw.kind == UVM_WRITE);
    tr.addr = rw.addr[3:0];
    tr.data = rw.data[31:0];
    tr.strb = rw.byte_en[3:0];
    tr.aw_delay = 0;
    tr.w_delay = 0;
    tr.ar_delay = 0;
    tr.bready_delay = 0;
    tr.rready_delay = 0;
    return tr;
  endfunction

  function void bus2reg(uvm_sequence_item bus_item,
                        ref uvm_reg_bus_op rw);
    axi_pwm_item tr;
    if (!$cast(tr, bus_item)) begin
      `uvm_fatal("RAL_ADAPTER", "Unexpected bus item type in bus2reg")
      return;
    end
    rw.kind = tr.is_write ? UVM_WRITE : UVM_READ;
    rw.addr = tr.addr;
    rw.data = tr.is_write ? tr.data : tr.read_data;
    rw.byte_en = tr.strb;
    rw.status = tr.aborted ? UVM_NOT_OK :
                ((tr.resp == 2'b00) ? UVM_IS_OK : UVM_NOT_OK);
  endfunction
endclass
