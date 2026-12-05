// Two ROM-driven songs. Y coordinates are in the original 640x480 space.
module song_game #(parameter STEP_CYCLES=2500000)(
 input clk, resetn, start, key_valid, input [1:0] key_lane,
 output reg [1:0] screen, output reg selected,
 output reg [3:0] active, output wire [7:0] lanes,
 output wire [35:0] ys, output reg [7:0] score,
 output reg hit, output reg [1:0] hit_lane, output reg wrong_key);
 localparam MENU=0, PLAY=1, OVER=2, COMPLETE=3;
 localparam SPAWN_Y=50, HIT_START=210, MISS_Y=334, STEP=8;
 reg [1:0] lane [0:3];
 reg [8:0] y [0:3];
 reg [7:0] slow_song [0:31], fast_song [0:31];
 initial begin
  $readmemh("songs/mellow.mem",slow_song);
  $readmemh("songs/energetic.mem",fast_song);
 end
 reg [5:0] event_index;
 reg [5:0] wait_steps;
 wire tick;
 tile_timer #(.TICKS_PER_MOVE(STEP_CYCLES)) timer(clk,resetn,tick);
 // Each ROM word: upper six bits = ticks to next note, lower two = lane.
 wire [7:0] next_event = selected ? fast_song[event_index[4:0]] : slow_song[event_index[4:0]];
 wire [1:0] next_lane = next_event[1:0];
 wire [5:0] interval = next_event[7:2] < 10 ? 6'd10 : next_event[7:2];
 reg [3:0] finish_wait;
 reg free_found, clear_lane, hit_found, miss;
 reg [1:0] free_slot, hit_slot;
 integer i,j;
 genvar g;
 generate for(g=0;g<4;g=g+1) begin: pack
  assign lanes[g*2+1:g*2]=lane[g];
  assign ys[g*9+8:g*9]=y[g];
 end endgenerate
 always @* begin
  free_found=0; clear_lane=1; hit_found=0; miss=0; free_slot=0; hit_slot=0;
  for(i=0;i<4;i=i+1) begin
   if(!active[i] && !free_found) begin free_found=1; free_slot=i; end
   if(active[i] && lane[i]==next_lane && y[i]<SPAWN_Y+60) clear_lane=0;
   if(active[i] && key_valid && lane[i]==key_lane && y[i]>=HIT_START && y[i]<MISS_Y) begin
    if(!hit_found || y[i]>y[hit_slot]) begin hit_found=1; hit_slot=i; end
   end
  end
  for(i=0;i<4;i=i+1)
   if(active[i] && y[i]+STEP>=MISS_Y && !(hit_found && hit_slot==i)) miss=1;
 end
 always @(posedge clk or negedge resetn) begin
  if(!resetn) begin
   screen<=MENU; selected<=0; active<=0; score<=0; hit<=0; hit_lane<=0; wrong_key<=0;
   event_index<=0; wait_steps<=0; finish_wait<=0;
   for(j=0;j<4;j=j+1) begin lane[j]<=0; y[j]<=0; end
  end else begin
   hit<=0; wrong_key<=0;
   case(screen)
    MENU: begin
     if(key_valid && key_lane==0) selected<=0;
     if(key_valid && key_lane==1) selected<=1;
     if(start) begin screen<=PLAY; active<=0; score<=0; event_index<=0; wait_steps<=0; finish_wait<=0; end
    end
    PLAY: begin
     if(tick && miss) begin screen<=OVER; active<=0; end
     else begin
      if(key_valid && !hit_found && (event_index<32 || active!=0)) begin
       wrong_key<=1;
       if(score!=0) score<=score-1'b1;
      end
      if(hit_found) begin active[hit_slot]<=0; score<=score+1'b1; hit<=1; hit_lane<=lane[hit_slot]; end
      if(tick) begin
       for(j=0;j<4;j=j+1)
        if(active[j] && !(hit_found && hit_slot==j)) y[j]<=y[j]+STEP;
       if(event_index<32) begin
        if(wait_steps!=0) wait_steps<=wait_steps-1'b1;
        else if(free_found && clear_lane) begin
         active[free_slot]<=1; lane[free_slot]<=next_lane; y[free_slot]<=SPAWN_Y;
         event_index<=event_index+1'b1; wait_steps<=interval-1'b1;
        end
       end else if(active==0) begin
        // Let the last audio note finish before stopping the audio FIFO.
        if(finish_wait==8) screen<=COMPLETE;
        else finish_wait<=finish_wait+1'b1;
       end
      end
     end
    end
    OVER,COMPLETE: if(start) begin screen<=MENU; active<=0; end
    default: screen<=MENU;
   endcase
  end
 end
endmodule
