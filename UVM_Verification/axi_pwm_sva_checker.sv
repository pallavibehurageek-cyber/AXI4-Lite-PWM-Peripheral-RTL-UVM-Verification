module axi_pwm_sva_checker (
  input logic        ACLK,
  input logic        ARESETN,
  input logic [3:0]  AWADDR,
  input logic        AWVALID,
  input logic        AWREADY,
  input logic [31:0] WDATA,
  input logic [3:0]  WSTRB,
  input logic        WVALID,
  input logic        WREADY,
  input logic [1:0]  BRESP,
  input logic        BVALID,
  input logic        BREADY,
  input logic [3:0]  ARADDR,
  input logic        ARVALID,
  input logic        ARREADY,
  input logic [31:0] RDATA,
  input logic [1:0]  RRESP,
  input logic        RVALID,
  input logic        RREADY,
  input logic        PWM_OUT,
  input logic        PWM_IRQ
);

  property p_aw_payload_stable_until_handshake;
    @(posedge ACLK) disable iff (!ARESETN)
      AWVALID && !AWREADY |=> AWVALID && $stable(AWADDR);
  endproperty
  assert property (p_aw_payload_stable_until_handshake)
    else $error("AXI4-Lite AW payload changed before handshake");

  property p_w_payload_stable_until_handshake;
    @(posedge ACLK) disable iff (!ARESETN)
      WVALID && !WREADY |=> WVALID && $stable({WDATA, WSTRB});
  endproperty
  assert property (p_w_payload_stable_until_handshake)
    else $error("AXI4-Lite W payload changed before handshake");

  property p_b_response_stable_until_handshake;
    @(posedge ACLK) disable iff (!ARESETN)
      BVALID && !BREADY |=> BVALID && $stable(BRESP);
  endproperty
  assert property (p_b_response_stable_until_handshake)
    else $error("AXI4-Lite B response changed before handshake");

  property p_ar_payload_stable_until_handshake;
    @(posedge ACLK) disable iff (!ARESETN)
      ARVALID && !ARREADY |=> ARVALID && $stable(ARADDR);
  endproperty
  assert property (p_ar_payload_stable_until_handshake)
    else $error("AXI4-Lite AR payload changed before handshake");

  property p_r_response_stable_until_handshake;
    @(posedge ACLK) disable iff (!ARESETN)
      RVALID && !RREADY |=> RVALID && $stable({RDATA, RRESP});
  endproperty
  assert property (p_r_response_stable_until_handshake)
    else $error("AXI4-Lite R response changed before handshake");

  assert property (@(posedge ACLK) disable iff (!ARESETN) BVALID |-> BRESP == 2'b00)
    else $error("AXI4-Lite B response is not OKAY");
  assert property (@(posedge ACLK) disable iff (!ARESETN) RVALID |-> RRESP == 2'b00)
    else $error("AXI4-Lite R response is not OKAY");

  cover property (@(posedge ACLK) disable iff (!ARESETN) AWVALID && AWREADY);
  cover property (@(posedge ACLK) disable iff (!ARESETN) WVALID && WREADY);
  cover property (@(posedge ACLK) disable iff (!ARESETN) BVALID && BREADY);
  cover property (@(posedge ACLK) disable iff (!ARESETN) ARVALID && ARREADY);
  cover property (@(posedge ACLK) disable iff (!ARESETN) RVALID && RREADY);
  cover property (@(posedge ACLK) disable iff (!ARESETN) PWM_OUT ##[1:50] !PWM_OUT);
  cover property (@(posedge ACLK) disable iff (!ARESETN) !PWM_OUT ##[1:50] PWM_OUT);
  cover property (@(posedge ACLK) disable iff (!ARESETN) PWM_IRQ);

endmodule
