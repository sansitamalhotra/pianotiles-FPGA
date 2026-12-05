`timescale 1ns/1ps
module tb_song_game;
 reg clk=0; always #5 clk=~clk;
 reg resetn=0,start=0,key_valid=0; reg [1:0] key_lane=0;
 wire [1:0] screen; wire selected; wire [3:0] active;
 wire [7:0] lanes,score; wire [35:0] ys; wire hit,wrong_key; wire [1:0] hit_lane;
 song_game #(.STEP_CYCLES(4)) dut(clk,resetn,start,key_valid,key_lane,screen,selected,active,lanes,ys,score,hit,hit_lane,wrong_key);
 integer i,j,k,errors=0; reg found; reg [8:0] yi,yj;
 task press_start; begin @(negedge clk); start=1; @(negedge clk); start=0; end endtask
 task choose_fast; begin @(negedge clk); key_lane=1; key_valid=1; @(negedge clk); key_valid=0; end endtask
 task check_spacing; begin
  for(i=0;i<4;i=i+1) for(j=i+1;j<4;j=j+1) begin
   yi=ys[i*9+:9]; yj=ys[j*9+:9];
   if(active[i] && active[j] && lanes[i*2+:2]==lanes[j*2+:2] && ((yi>=yj ? yi-yj : yj-yi)<50)) begin
    $display("FAIL: overlapping tiles"); errors=errors+1;
   end
  end
 end endtask
 initial begin
  repeat(4) @(negedge clk); resetn=1; press_start;
  // Deliberately miss the first note.
  repeat(200) @(negedge clk);
  if(screen!=2 || score!=0 || active!=0) begin $display("FAIL: game over"); errors=errors+1; end
  press_start; choose_fast;
  if(screen!=0 || selected!=1) begin $display("FAIL: menu selection"); errors=errors+1; end
  press_start;
  // Play all notes, using the real hit window and checking spacing.
  for(k=0;k<10000 && screen==1;k=k+1) begin
   @(negedge clk); key_valid=0; found=0; check_spacing;
   for(i=0;i<4;i=i+1) if(!found && active[i] && ys[i*9+:9]>=274 && ys[i*9+:9]<334) begin
    key_lane=lanes[i*2+:2]; key_valid=1; found=1;
   end
  end
  key_valid=0;
  if(screen!=3 || score!=32) begin $display("FAIL: completion score=%d screen=%d",score,screen); errors=errors+1; end
  press_start; press_start;
  if(screen!=1 || score!=0) begin $display("FAIL: restart"); errors=errors+1; end
  if(errors==0) $display("PASS: miss, menu, spacing, all 32 hits, completion, restart");
  else $display("FAIL: %d errors",errors);
  $finish;
 end
endmodule
