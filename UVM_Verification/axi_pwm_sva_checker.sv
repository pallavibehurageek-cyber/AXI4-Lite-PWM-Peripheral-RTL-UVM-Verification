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

  default clocking axi_clk @(posedge ACLK); endclocking

  // Master request payloads must remain stable until accepted.
  property p_aw_stable_until_handshake;
    disable iff (!ARESETN)
      AWVALID && !AWREADY |=> AWVALID && $stable(AWADDR);
  endproperty
  assert property (p_aw_stable_until_handshake)
    else $error("AWVALID/AWADDR changed before handshake");

  property p_w_stable_until_handshake;
    disable iff (!ARESETN)
      WVALID && !WREADY |=> WVALID && $stable({WDATA, WSTRB});
  endproperty
  assert property (p_w_stable_until_handshake)
    else $error("WVALID/WDATA/WSTRB changed before handshake");

  property p_ar_stable_until_handshake;
    disable iff (!ARESETN)
      ARVALID && !ARREADY |=> ARVALID && $stable(ARADDR);
  endproperty
  assert property (p_ar_stable_until_handshake)
    else $error("ARVALID/ARADDR changed before handshake");

  // Slave response payloads must remain stable under backpressure.
  property p_b_stable_until_handshake;
    disable iff (!ARESETN)
      BVALID && !BREADY |=> BVALID && $stable(BRESP);
  endproperty
  assert property (p_b_stable_until_handshake)
    else $error("BVALID/BRESP changed while BREADY was low");

  property p_r_stable_until_handshake;
    disable iff (!ARESETN)
      RVALID && !RREADY |=> RVALID && $stable({RDATA, RRESP});
  endproperty
  assert property (p_r_stable_until_handshake)
    else $error("RVALID/RDATA/RRESP changed while RREADY was low");

  // This RTL currently returns OKAY for all responses.
  assert property (disable iff (!ARESETN) BVALID |-> BRESP == 2'b00)
    else $error("Unexpected write response code");
  assert property (disable iff (!ARESETN) RVALID |-> RRESP == 2'b00)
    else $error("Unexpected read response code");

  // Catch X/Z payloads whenever a request is active.
  assert property (disable iff (!ARESETN) AWVALID |-> !$isunknown(AWADDR))
    else $error("Unknown AWADDR while AWVALID is asserted");
  assert property (disable iff (!ARESETN) WVALID |-> !$isunknown({WDATA, WSTRB}))
    else $error("Unknown WDATA/WSTRB while WVALID is asserted");
  assert property (disable iff (!ARESETN) ARVALID |-> !$isunknown(ARADDR))
    else $error("Unknown ARADDR while ARVALID is asserted");
  assert property (disable iff (!ARESETN) !$isunknown({PWM_OUT, PWM_IRQ}))
    else $error("PWM output or interrupt is unknown outside reset");

  // Synchronous active-low reset clears the interface outputs.
  assert property (@(posedge ACLK) !ARESETN |=>
    !AWREADY && !WREADY && !BVALID && !ARREADY && !RVALID)
    else $error("AXI ready/valid outputs did not clear during reset");

  // Channel handshake and peripheral activity coverage.
  cover property (disable iff (!ARESETN) AWVALID && AWREADY);
  cover property (disable iff (!ARESETN) WVALID && WREADY);
  cover property (disable iff (!ARESETN) BVALID && BREADY);
  cover property (disable iff (!ARESETN) ARVALID && ARREADY);
  cover property (disable iff (!ARESETN) RVALID && RREADY);

  // Both legal AW/W presentation orders and same-cycle presentation.
  cover property (disable iff (!ARESETN)
    WVALID && !WREADY ##[1:20] AWVALID && AWREADY
    ##[1:20] WVALID && WREADY);
  cover property (disable iff (!ARESETN)
    AWVALID && AWREADY ##[1:20] WVALID && WREADY);
  cover property (disable iff (!ARESETN) AWVALID && WVALID);

  // Response channel stalls followed by acceptance.
  cover property (disable iff (!ARESETN)
    BVALID && !BREADY ##[1:20] BVALID && BREADY);
  cover property (disable iff (!ARESETN)
    RVALID && !RREADY ##[1:20] RVALID && RREADY);

  // Independent read and write channels may be active at the same time.
  cover property (disable iff (!ARESETN)
    (AWVALID || WVALID || BVALID) && (ARVALID || RVALID));

  // Observable PWM transitions and interrupt assertion.
  cover property (disable iff (!ARESETN) PWM_OUT ##[1:50] !PWM_OUT);
  cover property (disable iff (!ARESETN) !PWM_OUT ##[1:50] PWM_OUT);
  cover property (disable iff (!ARESETN) PWM_IRQ);

endmodule
