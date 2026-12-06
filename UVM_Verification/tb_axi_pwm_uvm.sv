`timescale 1ns/1ps

module tb_axi_pwm_uvm;
  import uvm_pkg::*;
  import axi_pwm_uvm_pkg::*;

  logic ACLK = 1'b0;
  axi_pwm_if axi_if(ACLK);

  always #5 ACLK = ~ACLK;

  axi4_lite_pwm dut (
    .ACLK(ACLK),
    .ARESETN(axi_if.ARESETN),
    .AWADDR(axi_if.AWADDR),
    .AWVALID(axi_if.AWVALID),
    .AWREADY(axi_if.AWREADY),
    .WDATA(axi_if.WDATA),
    .WSTRB(axi_if.WSTRB),
    .WVALID(axi_if.WVALID),
    .WREADY(axi_if.WREADY),
    .BRESP(axi_if.BRESP),
    .BVALID(axi_if.BVALID),
    .BREADY(axi_if.BREADY),
    .ARADDR(axi_if.ARADDR),
    .ARVALID(axi_if.ARVALID),
    .ARREADY(axi_if.ARREADY),
    .RDATA(axi_if.RDATA),
    .RRESP(axi_if.RRESP),
    .RVALID(axi_if.RVALID),
    .RREADY(axi_if.RREADY),
    .PWM_OUT(axi_if.PWM_OUT),
    .PWM_IRQ(axi_if.PWM_IRQ)
  );

  axi_pwm_sva_checker sva_checker (
    .ACLK(ACLK),
    .ARESETN(axi_if.ARESETN),
    .AWADDR(axi_if.AWADDR), .AWVALID(axi_if.AWVALID), .AWREADY(axi_if.AWREADY),
    .WDATA(axi_if.WDATA), .WSTRB(axi_if.WSTRB),
    .WVALID(axi_if.WVALID), .WREADY(axi_if.WREADY),
    .BRESP(axi_if.BRESP), .BVALID(axi_if.BVALID), .BREADY(axi_if.BREADY),
    .ARADDR(axi_if.ARADDR), .ARVALID(axi_if.ARVALID), .ARREADY(axi_if.ARREADY),
    .RDATA(axi_if.RDATA), .RRESP(axi_if.RRESP),
    .RVALID(axi_if.RVALID), .RREADY(axi_if.RREADY),
    .PWM_OUT(axi_if.PWM_OUT), .PWM_IRQ(axi_if.PWM_IRQ)
  );

  // Set up UVM while reset is asserted so reset coverage is observable.
  initial begin
    axi_if.ARESETN = 1'b0;
    axi_if.AWADDR = '0;
    axi_if.AWVALID = 1'b0;
    axi_if.WDATA = '0;
    axi_if.WSTRB = '0;
    axi_if.WVALID = 1'b0;
    axi_if.BREADY = 1'b0;
    axi_if.ARADDR = '0;
    axi_if.ARVALID = 1'b0;
    axi_if.RREADY = 1'b0;

    uvm_config_db #(virtual axi_pwm_if)::set(null, "*", "vif", axi_if);
    run_test();
  end

  initial begin
    repeat (5) @(posedge ACLK);
    @(negedge ACLK);
    axi_if.ARESETN = 1'b1;
  end
endmodule
