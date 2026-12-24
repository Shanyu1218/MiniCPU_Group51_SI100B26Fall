module tb;
 reg clk=0,reset=1;
 always #5 clk=~clk;
 wire s,f;
 // The monitor below samples ports hierarchically with the stage registers.
 cpu #(.PIPE(0)) sc(.clk(clk),.reset(reset),.switches(8'b0),.fault(s),
                   .pc(),.store(),.address(),.data(),.mask(),.stall(),.flush());
 cpu #(.PIPE(1)) pl(.clk(clk),.reset(reset),.switches(8'b0),.fault(f),
                   .pc(),.store(),.address(),.data(),.mask(),.stall(),.flush());
 wire [7:0] led;
 fpga_top board(clk,!reset,led);
 integer stalls=0, redirects=0,ns=0,np=0;
 task check(input integer index,input [31:0] addr,input [3:0] m,input [31:0] d);
 begin
   $display("store #%0d addr=%h mask=%h data=%h",index,addr,m,d);
   case(index)
    0: if({addr,m,d}!=={32'd0,4'hf,32'd15}) $fatal(1,"sum expected addr=0 data=15 actual addr=%h data=%h",addr,d);
    1: if({addr,m,d}!=={32'd4,4'hf,32'd30}) $fatal(1,"load-use expected addr=4 data=30 actual addr=%h data=%h",addr,d);
    2: if({addr,m,d[15:8]}!=={32'd1,4'h2,8'hff}) $fatal(1,"byte expected addr=1 byte=ff actual addr=%h data=%h",addr,d);
    3: if({addr,m,d[31:16]}!=={32'd2,4'hc,16'hffff}) $fatal(1,"half expected addr=2 half=ffff actual addr=%h data=%h",addr,d);
    4: if({addr,m,d}!=={32'd252,4'hf,32'd90}) $fatal(1,"signature expected addr=252 data=90 actual addr=%h data=%h",addr,d);
    default:$fatal(1,"extra store");
   endcase
 end endtask
 always @(posedge clk) if(!reset) begin
   $display("time=%0t IF=%h ID=%b:%h EX=%b:%h insn=%h rs1=%d rawA=%h a=%h rs2=%d rawB=%h b=%h MEM=%b:w%b:x%0d:%h WB=%b:w%b:x%0d:%h stall=%b flush=%b",
     $time,pl.pc,pl.dv,pl.dp,pl.xv,pl.xp,pl.i,pl.i[19:15],pl.xa,pl.a,pl.i[24:20],pl.xb,pl.b,
     pl.mv,pl.mwrite,pl.md,pl.my,pl.wv,pl.wwe,pl.wd,pl.wy,pl.stall,pl.flush);
   if(s||f) $fatal(1,"fault");
   if(pl.stall) stalls=stalls+1;
   if(pl.flush) redirects=redirects+1;
   if(sc.store) begin check(ns,sc.address,sc.mask,sc.data);ns=ns+1;end
   if(pl.store) begin check(np,pl.address,pl.mask,pl.data);np=np+1;end
 end
 initial begin
   repeat(4) @(negedge clk);
   reset=0;
   repeat(200) @(negedge clk);
   if(ns!=5||np!=5||stalls!=3||redirects<7||led!==8'h5a)
     $fatal(1,"expected 5 stores each, stalls=3 redirects>=7 [fc]=5a actual %d %d %d %d %h",ns,np,stalls,redirects,led);
   if(sc.ram[0]!==32'hffffff0f||pl.ram[0]!==32'hffffff0f)
     $fatal(1,"[0] expected ffffff0f actual SC=%h PIPE=%h",sc.ram[0],pl.ram[0]);
   $display("PASS SC PIPE LED stalls=%d redirects=%d",stalls,redirects);
   $finish;
 end
endmodule
