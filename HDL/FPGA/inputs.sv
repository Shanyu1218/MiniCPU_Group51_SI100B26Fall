module inputs_sync(input wire clk,reset_n,input wire [7:0] sw,
                   output wire reset,output wire [7:0] buttons);
  (* ASYNC_REG="TRUE" *) reg [2:0] release_pipe=0;
  (* ASYNC_REG="TRUE" *) reg [7:0] meta=0, stable=0;
  always @(posedge clk or negedge reset_n)
    if (!reset_n) release_pipe<=0;
    else release_pipe<={release_pipe[1:0],1'b1};
  always @(posedge clk) begin
    meta<=sw;
    stable<=meta;
  end
  assign reset=!release_pipe[2];
  assign buttons=stable;
endmodule
