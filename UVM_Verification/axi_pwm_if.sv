interface axi_pwm_if(input logic ACLK);
  logic ARESETN;

  logic [3:0]  AWADDR;
  logic        AWVALID;
  logic        AWREADY;

  logic [31:0] WDATA;
  logic [3:0]  WSTRB;
  logic        WVALID;
  logic        WREADY;

  logic [1:0]  BRESP;
  logic        BVALID;
  logic        BREADY;

  logic [3:0]  ARADDR;
  logic        ARVALID;
  logic        ARREADY;

  logic [31:0] RDATA;
  logic [1:0]  RRESP;
  logic        RVALID;
  logic        RREADY;

  logic PWM_OUT;
  logic PWM_IRQ;
endinterface
