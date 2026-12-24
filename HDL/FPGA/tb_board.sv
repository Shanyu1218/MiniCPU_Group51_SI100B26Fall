module tb_smoke;
  reg clk=0,rst_n=0;
  reg [7:0] sw=0;
  wire [15:0] led;
  always #5 clk=~clk;
  smoke_top #(.TICKS(4)) dut(clk,rst_n,sw,led);
  integer i;
  reg [7:0] one;
  initial begin
    repeat(4) @(negedge clk);
    if(led!==0) $fatal(1,"reset expected 0000 actual %h",led);
    rst_n=1;
    repeat(3) @(negedge clk);
    one=1;
    for(i=0;i<256;i=i+1) begin
      sw=i[7:0];
      repeat(3) @(negedge clk);
      if(led!=={one,sw}) $fatal(1,"LED expected %h actual %h",{one,sw},led);
      @(negedge clk);
      one={one[6:0],one[7]};
    end
    rst_n=0;
    repeat(2) @(negedge clk);
    if(led!==0) $fatal(1,"second reset expected 0000 actual %h",led);
    $display("PASS smoke 256 switches, 32 rotations and reset");
    $finish;
  end
endmodule

module tb_result;
  reg clk=0,rst_n=0;
  wire [15:0] led;
  always #5 clk=~clk;
  board_top dut(clk,rst_n,8'h00,led);
  integer count=0;
  always @(posedge clk) if(!dut.reset) begin
    if(dut.err) $fatal(1,"CPU fault pc=%h",dut.core.pc);
    if(dut.wr) begin
      if(count==0 && {dut.addr,dut.lanes,dut.d}!=={32'd0,4'hf,32'd15})
        $fatal(1,"expected [0]=15 actual [%h]=%h",dut.addr,dut.d);
      if(count==1 && {dut.addr,dut.lanes,dut.d}!=={32'd252,4'hf,32'h0f1e})
        $fatal(1,"expected [fc]=0f1e actual [%h]=%h",dut.addr,dut.d);
      if(count>1) $fatal(1,"extra store [%h]=%h",dut.addr,dut.d);
      count=count+1;
    end
  end
  integer rep;
  initial begin
    for(rep=0;rep<2;rep=rep+1) begin
      rst_n=0;
      repeat(5) @(negedge clk);
      if(led!==0) $fatal(1,"reset expected 0000 actual %h",led);
      count=0;
      rst_n=1;
      repeat(150) @(negedge clk);
      if(count!=2 || led!==16'h0f1e) $fatal(1,"[fc] expected 0f1e actual %h stores=%0d",led,count);
    end
    $display("PASS result [0]=15 [fc]=0F1E on both boots");
    $finish;
  end
endmodule

module tb_interactive;
  reg clk=0,rst_n=0;
  reg [7:0] sw=0;
  wire [15:0] led;
  always #5 clk=~clk;
  board_top dut(clk,rst_n,sw,led);
  integer i,stores=0,before_count;
  reg [7:0] prod;
  always @(posedge clk) if(!dut.reset) begin
    if(dut.err) $fatal(1,"CPU fault pc=%h",dut.core.pc);
    if(dut.wr) begin
      if({dut.addr,dut.lanes}!=={32'd252,4'hf})
        $fatal(1,"expected sw [fc] actual [%h] mask=%h",dut.addr,dut.lanes);
      if(dut.d[7:0]!==({4'b0,dut.d[15:12]}*{4'b0,dut.d[11:8]}))
        $fatal(1,"bad product [fc] input=%h actual=%h",dut.d[15:8],dut.d[7:0]);
      stores=stores+1;
    end
  end
  initial begin
    repeat(5) @(negedge clk);
    rst_n=1;
    for(i=0;i<256;i=i+1) begin
      sw=i[7:0];
      prod=(i>>4)*(i&15);
      before_count=stores;
      repeat(210) @(negedge clk);
      if(stores==before_count || led!=={sw,prod})
        $fatal(1,"[fc] expected %h actual %h",{sw,prod},led);
    end
    $display("PASS interactive 256 inputs, %0d stores, FF -> %h",stores,led);
    $finish;
  end
endmodule
