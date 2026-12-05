// Four lane notes, wrong-key buzz and result melodies.
// Count samples only when the audio controller accepts them.
module hit_sound(input clk, resetn, input [1:0] screen,
 input allowed, hit, wrong_key, input [1:0] lane,
 output write_sample, output [31:0] sample);
 localparam IDLE=3'd0, NOTE=3'd1, ERROR_TONE=3'd2,
            LOSE=3'd3, WIN=3'd4, START_TONE=3'd5;
 reg [2:0] sound;
 reg [1:0] previous_screen, stage;
 reg [15:0] remaining;
 reg [8:0] counter, half_period;
 reg polarity;
 // Keep feeding silence between effects and in the menu.
 assign write_sample = resetn && allowed;
 wire [31:0] amplitude = remaining > 16'd1024 ?
                         32'h18000000 : ({16'd0,remaining} << 18);
 assign sample = (remaining==0 || sound==IDLE) ? 32'd0 :
                 (polarity ? amplitude : (32'd0-amplitude));
 always @(posedge clk) begin
  if(!resetn) begin
   previous_screen<=0; sound<=IDLE; stage<=0; remaining<=0;
   counter<=0; half_period<=92; polarity<=0;
  end else begin
   previous_screen<=screen;
   if(screen!=previous_screen && (screen==2'd2 || screen==2'd3)) begin
    sound <= screen==2'd2 ? LOSE : WIN;
    stage<=0; remaining<=12000; counter<=0; polarity<=1;
    half_period <= 9'd92;
   end else if(screen==2'd1 && previous_screen==2'd0) begin
    sound<=START_TONE; stage<=0; remaining<=6000;
    counter<=0; polarity<=1; half_period<=9'd73;
   end else if(screen==2'd0) begin
    sound<=IDLE; remaining<=0; counter<=0; polarity<=0;
   end else if(screen==2'd1 && hit) begin
    sound<=NOTE; remaining<=5760; counter<=0; polarity<=1;
    case(lane)
     2'd0: half_period<=92;
     2'd1: half_period<=73;
     2'd2: half_period<=61;
     2'd3: half_period<=46;
    endcase
   end else if(screen==2'd1 && wrong_key) begin
    sound<=ERROR_TONE; remaining<=4800; counter<=0; polarity<=1;
    half_period<=200;
   end else if(write_sample && remaining!=0) begin
    if(remaining==1) begin
     counter<=0; polarity<=1;
     if((sound==LOSE || sound==WIN || sound==START_TONE) && stage<2) begin
      stage<=stage+1'b1;
      remaining<=sound==START_TONE ? 16'd6000 : 16'd12000;
      if(sound==START_TONE) half_period<=stage==0 ? 9'd55 : 9'd37;
      else if(sound==LOSE) half_period<= stage==0 ? 9'd146 : 9'd220;
      else half_period<= stage==0 ? 9'd61 : 9'd46;
     end else begin sound<=IDLE; remaining<=0; end
    end else begin
     remaining<=remaining-1'b1;
     if(counter>=half_period-1'b1) begin counter<=0; polarity<=~polarity; end
     else counter<=counter+1'b1;
    end
   end
  end
 end
endmodule
