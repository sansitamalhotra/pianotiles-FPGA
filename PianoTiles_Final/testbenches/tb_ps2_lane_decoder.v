`timescale 1ns/1ps
module tb_ps2_lane_decoder;
 reg clk=0;
 reg resetn=0;
 reg ps2_clk=1;
 reg ps2_dat=1;
 wire valid;
 wire [1:0] lane;
 wire [7:0] last_code;
 integer seen=0;
 always #10 clk=~clk;
 ps2_lane_decoder dut(.clk(clk),.resetn(resetn),.ps2_clk(ps2_clk),
  .ps2_dat(ps2_dat),.valid(valid),.lane(lane),.last_code(last_code));
 always @(posedge clk) if (valid) begin
   $display("recognized lane %d code %02h", lane,last_code);
   if(lane !== seen[1:0]) $fatal(1,"Unexpected lane: expected %d got %d",seen,lane);
   seen=seen+1;
 end
 task send_bit(input value);
 begin
   ps2_dat=value;
   #300; ps2_clk=0;
   #300; ps2_clk=1;
   #300;
 end endtask
 task send_byte(input [7:0] code);
 integer i;
 begin
   send_bit(0);
   for(i=0;i<8;i=i+1) send_bit(code[i]);
   send_bit(~^code); // odd parity
   send_bit(1);
 end endtask
 initial begin
   #100; resetn=1;
   send_byte(8'h1C); // A
   send_byte(8'h1B); // S
   send_byte(8'h23); // D
   send_byte(8'h2B); // F
   send_byte(8'hF0); send_byte(8'h1C); // release A: must not count
   #2000;
   if(seen !== 4) $fatal(1,"Expected four keypresses, saw %d",seen);
   $display("PASS PS/2 A,S,D,F make codes and F0 break suppression");
   $finish;
 end
 initial begin #1000000; $fatal(1,"PS2 test timed out"); end
endmodule
