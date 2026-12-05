`timescale 1ns/1ps
module tb_hit_sound;
 reg clk=0; always #5 clk=~clk;
 reg resetn=0, allowed=1, hit=0, wrong_key=0;
 reg [1:0] screen=0, lane=0;
 wire write_sample; wire [31:0] sample;
 hit_sound dut(clk,resetn,screen,allowed,hit,wrong_key,lane,write_sample,sample);
 integer errors=0;
 task expect_sound;
  input [2:0] expected;
  begin
   repeat(3) @(negedge clk);
   if(dut.sound!==expected || sample===0 || !write_sample) begin
    $display("FAIL sound %d",expected); errors=errors+1;
   end
  end
 endtask
 initial begin
  repeat(3) @(negedge clk); resetn=1;
  @(negedge clk); screen=1; expect_sound(5);
  @(negedge clk); hit=1; lane=2;
  @(negedge clk); hit=0; expect_sound(1);
  @(negedge clk); wrong_key=1;
  @(negedge clk); wrong_key=0; expect_sound(2);
  @(negedge clk); screen=2; expect_sound(3);
  repeat(36005) @(negedge clk);
  if(sample!==0) begin $display("FAIL: game-over sound did not end"); errors=errors+1; end
  screen=0; repeat(3) @(negedge clk); screen=1; expect_sound(5);
  screen=3; expect_sound(4);
  repeat(36005) @(negedge clk);
  if(sample!==0) begin $display("FAIL: completion sound did not end"); errors=errors+1; end
  if(errors==0) $display("PASS: start, hit, error, loss and win tones");
  else $display("FAIL: %d errors",errors);
  $finish;
 end
endmodule
