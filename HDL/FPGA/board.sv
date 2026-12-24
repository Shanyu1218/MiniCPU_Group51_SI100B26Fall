// Both CPU images use the same core and pinout. Only their ROM differs.
module board_top(input wire clk,reset_n,input wire [7:0] sw,output reg [15:0] led);
  wire core_clk,locked;
`ifdef EGO1_XILINX
  // 100 MHz * 10 / 40 = 25 MHz. Vivado derives this clock from sys100.
  wire feedback,fb_buf,slow;
  MMCME2_BASE #(.CLKIN1_PERIOD(10.0),.DIVCLK_DIVIDE(1),
    .CLKFBOUT_MULT_F(10.0),.CLKOUT0_DIVIDE_F(40.0)) mmcm (
    .CLKIN1(clk),.CLKFBIN(fb_buf),.CLKFBOUT(feedback),.CLKOUT0(slow),
    .LOCKED(locked),.PWRDWN(1'b0),.RST(1'b0));
  BUFG fb(.I(feedback),.O(fb_buf));
  BUFG cg(.I(slow),.O(core_clk));
`else
  // Portable functional simulation drives the CPU clock directly.
  assign core_clk=clk;
  assign locked=1'b1;
`endif
  wire reset,wr,err;
  wire [7:0] buttons;
  wire [31:0] addr,d;
  wire [3:0] lanes;
  inputs_sync sync_io(core_clk,reset_n && locked,sw,reset,buttons);
  cpu #(.PIPE(1),.MMIO(1),.IMAGE("program.hex")) core(
    .clk(core_clk),.reset(reset),.switches(buttons),.store(wr),
    .address(addr),.data(d),.mask(lanes),.fault(err),.pc(),.stall(),.flush());
  always @(posedge core_clk) begin
    if(reset) led<=0;
    else if(err) led<=16'hffee;
    else if(wr && addr==32'hfc && lanes==4'hf) led<=d[15:0];
  end
endmodule
