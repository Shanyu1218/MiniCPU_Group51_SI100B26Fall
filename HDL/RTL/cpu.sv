// MiniCPU. Separate word arrays, byte-addressed PC and effective addresses.
// PIPE=0: single-cycle. PIPE=1: IF ID EX MEM WB. Reset is synchronous.
module cpu #(parameter PIPE=1, parameter IMAGE="program.hex", parameter MMIO=0)(
 input wire clk,reset,
 input wire [7:0] switches,
 output wire [31:0] pc, output wire store,
 output wire [31:0] address,data, output wire [3:0] mask,
 output wire stall,flush,output reg fault);
 reg [31:0] rom[0:255], ram[0:255], rf[0:31];
 initial $readmemh(IMAGE,rom);
 reg [31:0] fetch_pc,di,dp,xi,xp,xa,xb;
 reg dv,xv,mv,wv,mwrite,wwe,mload,mstore;
 reg [31:0] my,mb,wy;
 reg [4:0] md,wd;
 reg [2:0] mf;
 assign pc=fetch_pc;
 wire [31:0] fi=rom[pc[9:2]];
 wire [31:0] id=PIPE?di:fi;
 wire [4:0] ra=id[19:15],rb=id[24:20];
 wire [31:0] da=!ra?0:(PIPE && wv && wwe && wd==ra)?wy:rf[ra];
 wire [31:0] db=!rb?0:(PIPE && wv && wwe && wd==rb)?wy:rf[rb];
 wire [31:0] i=PIPE?xi:fi,p=PIPE?xp:pc;
 wire valid=PIPE?xv:1'b1;
 wire [6:0] op=i[6:0];
 wire [2:0] f=i[14:12];
 wire [4:0] rd=i[11:7];
 function [31:0] bypass(input [4:0] r,input [31:0] orig,
                        input em,input [4:0] dm,input [31:0] ym,
                        input ew,input [4:0] dw,input [31:0] yw);
 begin
   bypass=!r?0:(em && dm==r)?ym:(ew && dw==r)?yw:orig;
 end endfunction
 wire [31:0] a=PIPE?bypass(i[19:15],xa,mv&&mwrite,md,my,wv&&wwe,wd,wy):da;
 wire [31:0] b=PIPE?bypass(i[24:20],xb,mv&&mwrite,md,my,wv&&wwe,wd,wy):db;
 wire [31:0] imm={{20{i[31]}},i[31:20]};
 wire [31:0] si={{20{i[31]}},i[31:25],i[11:7]};
 wire [31:0] bi={{19{i[31]}},i[31],i[7],i[30:25],i[11:8],1'b0};
 wire [31:0] ji={{11{i[31]}},i[31],i[19:12],i[20],i[30:21],1'b0};
 wire [31:0] u={i[31:12],12'b0},t=(op==7'h13)?imm:b;
 reg [31:0] y,target;
 reg we,ld,st,take,bad;
 always @* begin
   y=0; target=p+bi; we=1; ld=0; st=0; take=0; bad=0;
   case(op)
    7'h37:y=u;
    7'h17:y=p+u;
    7'h6f:begin take=1;target=p+ji;y=p+4;end
    7'h67:begin take=1;target=(a+imm)&32'hfffffffe;y=p+4;bad=f!=0;end
    7'h63:begin
      we=0;
      case(f)
       0:take=a==b; 1:take=a!=b;
       4:take=$signed(a)<$signed(b); 5:take=$signed(a)>=$signed(b);
       6:take=a<b; 7:take=a>=b;
       default:bad=1;
      endcase
    end
    7'h03:begin ld=1;y=a+imm;bad=(f==3||f>5);end
    7'h23:begin st=1;we=0;y=a+si;bad=f>2;end
    7'h13,7'h33:begin
      if(op==7'h33 || f==1 || f==5)
        bad=i[31:25]!=0 && !(i[31:25]==7'h20 && (f==5 || (f==0 && op==7'h33)));
      case(f)
       0:y=(op==7'h33 && i[30])?a-t:a+t;
       1:y=a<<t[4:0];
       2:y={31'b0,$signed(a)<$signed(t)};
       3:y={31'b0,a<t};
       4:y=a^t;
       5:if(i[30]) y=$signed(a)>>>t[4:0]; else y=a>>t[4:0];
       6:y=a|t;
       7:y=a&t;
      endcase
    end
    default:bad=1;
   endcase
   if((ld||st) && (|y[31:10] || (f[1:0]==1 && y[0]) || (f==2 && |y[1:0]))) bad=1;
   if(take && |target[1:0]) bad=1;
   if(|p[31:10]) bad=1;
 end
 wire ok=valid&&!bad&&!fault;
 assign flush=ok&&take;
 wire use_a=id[6:0]!=7'h37 && id[6:0]!=7'h17 && id[6:0]!=7'h6f;
 wire use_b=id[6:0]==7'h33 || id[6:0]==7'h63 || id[6:0]==7'h23;
 assign stall=PIPE&&dv&&ok&&ld&&rd!=0&&((use_a&&ra==rd)||(use_b&&rb==rd));
 assign address=PIPE?my:y;
 wire [2:0] fmt=PIPE?mf:f;
 wire [4:0] shift={address[1:0],3'b0};
 assign data=(PIPE?mb:b)<<shift;
 assign mask=(fmt==0?4'b0001:fmt==1?4'b0011:4'b1111)<<address[1:0];
 assign store=!reset&&(PIPE?(mv&&mstore):(ok&&st));
 // Board mode reserves 0xf8..0xfb for the synchronized switch input.
 wire sw_hit=MMIO && (address[31:2]==30'd62);
 wire [31:0] raw=(sw_hit ? {24'b0,switches} : ram[address[9:2]])>>shift;
 reg [31:0] value;
 always @* begin
   case(fmt)
    0:value={{24{raw[7]}},raw[7:0]};
    1:value={{16{raw[15]}},raw[15:0]};
    4:value={24'b0,raw[7:0]};
    5:value={16'b0,raw[15:0]};
    default:value=raw;
   endcase
 end
 wire [31:0] result=(PIPE?mload:ld)?value:address;
 integer n;
 always @(posedge clk) begin
   if(reset) begin
     fetch_pc<=0;dv<=0;xv<=0;mv<=0;wv<=0;fault<=0;
     for(n=0;n<32;n=n+1) rf[n]<=0;
   end else begin
     if(valid&&bad) fault<=1;
     if(!fault && !(valid&&bad) && !stall) fetch_pc<=flush?target:pc+4;
     if(!stall) begin di<=fi;dp<=pc;dv<=!flush;end
     xv<=dv&&!stall&&!flush;xi<=id;xp<=dp;xa<=da;xb<=db;
     mv<=ok;md<=rd;my<=y;mb<=b;mf<=f;mload<=ld;mstore<=st;mwrite<=we;
     wv<=mv;wd<=md;wy<=result;wwe<=mwrite;
     if(PIPE) begin
       if(wv&&wwe&&wd!=0) rf[wd]<=wy;
     end else if(ok&&we&&rd!=0) rf[rd]<=result;
     for(n=0;n<4;n=n+1)
       if(store&&!sw_hit&&mask[n]) ram[address[9:2]][8*n+:8]<=data[8*n+:8];
   end
 end
endmodule

module fpga_top(input wire clk,reset_n,output reg [7:0] led);
 reg [1:0] sync;
 always @(posedge clk or negedge reset_n)
   if(!reset_n) sync<=0; else sync<={sync[0],1'b1};
 wire reset=!sync[1];
 wire [31:0] addr,d;
 wire wr,err;
 cpu core(.clk(clk),.reset(reset),.switches(8'b0),.store(wr),.address(addr),.data(d),
          .pc(),.mask(),.stall(),.flush(),.fault(err));
 always @(posedge clk)
   if(reset) led<=0; else if(err) led<=8'hee; else if(wr&&addr==252) led<=d[7:0];
endmodule
