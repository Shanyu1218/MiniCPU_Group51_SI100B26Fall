// No CPU, ROM, clock IP or generated files required.
module smoke_top #(parameter integer TICKS=25_000_000)(
 input wire clk,reset_n,input wire [7:0] sw,output wire [15:0] led);
  wire reset;
  wire [7:0] buttons;
  inputs_sync sync_io(clk,reset_n,sw,reset,buttons);
  reg [31:0] ticks;
  reg [7:0] chase;
  always @(posedge clk) begin
    if(reset) begin ticks<=0; chase<=1; end
    else if(ticks==TICKS-1) begin
      ticks<=0;
      chase<={chase[6:0],chase[7]};
    end else ticks<=ticks+1;
  end
  assign led=reset ? 16'b0 : {chase,buttons};
endmodule
