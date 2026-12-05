`timescale 1ns/1ps
module tb_tile_game_core;
 reg clk=0;
 reg resetn=0;
 reg key_valid=0;
 reg [1:0] key_lane=0;
 wire [1:0] tile_lane;
 wire [8:0] tile_y;
 wire [7:0] score;
 wire hit_pulse;
 always #10 clk=~clk;
 tile_game_core #(.STEP_CYCLES(4),.STEP_PIXELS(4)) dut(
 .clk(clk),.resetn(resetn),.key_valid(key_valid),.key_lane(key_lane),
 .tile_lane(tile_lane),.tile_y(tile_y),.score(score),.hit_pulse(hit_pulse));
 initial begin
   $display("Starting tile core test...");
   #31; resetn=1;
   wait(tile_y>=226);
   @(negedge clk); key_lane=0; key_valid=1;
   @(negedge clk); key_valid=0;
   @(negedge clk);
   if(score !== 1 || tile_lane !== 1 || tile_y !== 60)
     $fatal(1,"Correct hit failed: score=%d lane=%d y=%d",score,tile_lane,tile_y);
   key_lane=0;key_valid=1;
   @(negedge clk);key_valid=0;
   @(negedge clk);
   if(score !== 1) $fatal(1,"Wrong key should not score");
   wait(tile_lane==2); // timeout/wrap advances to next lane
   $display("PASS tile game core: movement, correct key scoring, wrong key, lane advance");
   $finish;
 end
 initial begin #1000000; $fatal(1,"Tile test timed out"); end
endmodule
