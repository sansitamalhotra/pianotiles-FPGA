// Game drawing logic only. Course vga_adapter owns framebuffer and VGA timing.
// Snapshot game state once per sweep. ROM is synchronous, so delay coordinates one cycle.
module game_renderer(input clk,resetn,input [1:0] screen,input selected,input [3:0] active,input [7:0] lanes,input [35:0] ys,input [7:0] score,best,
 output reg [8:0] pixel_x,output reg [7:0] pixel_y,output reg [8:0] pixel_color,output pixel_write);
reg [8:0] x; reg [7:0] y;
reg [3:0] va; reg [7:0] vl; reg [35:0] vy; reg [1:0] screen_frame; reg selected_frame;
reg [3:0] draw_active; reg [7:0] draw_lanes; reg [35:0] draw_ys; reg [1:0] draw_screen; reg draw_selected, valid;
wire [17:0] row = {10'd0,y};
wire [17:0] base_addr = (screen_frame==1 ? 18'd76800 : (screen_frame>=2 ? 18'd153600 : 18'd0)) + (row << 8) + (row << 6) + {9'd0,x};
wire [17:0] rom_addr = (screen_frame==3 && y>=40 && y<100) ? 18'd230400 + ((row-40)<<8) + ((row-40)<<6) + x : base_addr;
wire [8:0] bg;
assign pixel_write = resetn && valid;
// Single-port image ROM. Only clock0 is used in ROM mode.
altsyncram background_rom (
 .clock0(clk),
 .address_a(rom_addr),
 .q_a(bg),
 .wren_a(1'b0),
 .clocken0(1'b1)
);
defparam
 background_rom.operation_mode = "ROM",
 background_rom.width_a = 9,
 background_rom.widthad_a = 18,
 background_rom.numwords_a = 249600,
 background_rom.width_byteena_a = 1,
 background_rom.outdata_reg_a = "UNREGISTERED",
 background_rom.init_file = "MIF/final_backgrounds.mif",
 background_rom.intended_device_family = "Cyclone V",
 background_rom.ram_block_type = "M10K",
 background_rom.clock_enable_input_a = "BYPASS",
 background_rom.clock_enable_output_a = "BYPASS",
 background_rom.power_up_uninitialized = "FALSE",
 background_rom.lpm_type = "altsyncram";
reg [7:0] score_frame, best_frame, draw_score, draw_best;
wire [3:0] score_tens = draw_score >= 30 ? 4'd3 : draw_score >= 20 ? 4'd2 : draw_score >= 10 ? 4'd1 : 4'd0;
wire [3:0] score_ones = draw_score - score_tens*10;
wire [3:0] best_tens = draw_best >= 30 ? 4'd3 : draw_best >= 20 ? 4'd2 : draw_best >= 10 ? 4'd1 : 4'd0;
wire [3:0] best_ones = draw_best - best_tens*10;
// Draw 5x7 decimal digits at 3x scale; no extra image RAM.
function digit_pixel;
 input [3:0] digit;
 input [4:0] dx, dy;
 reg [34:0] glyph;
 integer bit_index;
 begin
  case(digit)
   4'd0: glyph=35'b01110100011000110001100011000101110;
   4'd1: glyph=35'b00100011000010000100001000010001110;
   4'd2: glyph=35'b01110100010000100010001000100011111;
   4'd3: glyph=35'b11110000010000101110000010000111110;
   4'd4: glyph=35'b00010001100101010010111110001000010;
   4'd5: glyph=35'b11111100001000011110000010000111110;
   4'd6: glyph=35'b01110100001000011110100011000101110;
   4'd7: glyph=35'b11111000010001000100010000100001000;
   4'd8: glyph=35'b01110100011000101110100011000101110;
   4'd9: glyph=35'b01110100011000101111000010000101110;
   default: glyph=0;
  endcase
  bit_index=34-((dy/3)*5+(dx/3));
  digit_pixel=0;
  if(dx<15 && dy<21) digit_pixel=glyph[bit_index];
 end
endfunction
integer i; reg [9:0] left, top;
always @* begin
 pixel_color=bg; left=0; top=0; i=0;
 if(draw_screen==1) for(i=0;i<4;i=i+1) begin
  left=48+draw_lanes[i*2+:2]*61; top=draw_ys[i*9+:9] >> 1;
  if(draw_active[i] && pixel_x>=left && pixel_x<left+40 && pixel_y>=top && pixel_y<top+25 && pixel_y<191) begin
   pixel_color=9'h1F7;
   if(pixel_x<left+2 || pixel_x>=left+38 || pixel_y<top+2 || pixel_y>=top+23) pixel_color=9'h1FF;
  end
 end
 if(draw_screen>=2 && pixel_y>=119 && pixel_y<140) begin
  if(pixel_x>=72 && pixel_x<87 && digit_pixel(score_tens,pixel_x-72,pixel_y-119)) pixel_color=9'h1FF;
  if(pixel_x>=90 && pixel_x<105 && digit_pixel(score_ones,pixel_x-90,pixel_y-119)) pixel_color=9'h1FF;
  if(pixel_x>=215 && pixel_x<230 && digit_pixel(best_tens,pixel_x-215,pixel_y-119)) pixel_color=9'h1F8;
  if(pixel_x>=233 && pixel_x<248 && digit_pixel(best_ones,pixel_x-233,pixel_y-119)) pixel_color=9'h1F8;
 end
 if(draw_screen==0 && pixel_x>=47 && pixel_x<273 &&
    ((draw_selected==0 && pixel_y>=133 && pixel_y<156) || (draw_selected==1 && pixel_y>=160 && pixel_y<183))) begin
   if(pixel_x<49 || pixel_x>=271 || pixel_y==(draw_selected?160:133) || pixel_y==(draw_selected?182:155)) pixel_color=9'h1FF;
 end
end
always @(posedge clk or negedge resetn) begin
 if(!resetn) begin score_frame<=0;best_frame<=0;draw_score<=0;draw_best<=0;x<=0;y<=0;pixel_x<=0;pixel_y<=0;valid<=0;va<=0;vl<=0;vy<=0;screen_frame<=0;selected_frame<=0;draw_active<=0;draw_lanes<=0;draw_ys<=0;draw_screen<=0;draw_selected<=0;end
 else begin
  valid<=1; draw_score<=score_frame;draw_best<=best_frame;pixel_x<=x;pixel_y<=y;draw_active<=va;draw_lanes<=vl;draw_ys<=vy;draw_screen<=screen_frame;draw_selected<=selected_frame;
  if(x==319) begin x<=0; if(y==239) begin y<=0;score_frame<=score;best_frame<=best;va<=active;vl<=lanes;vy<=ys;screen_frame<=screen;selected_frame<=selected;end else y<=y+1'b1;end else x<=x+1'b1;
 end
end
endmodule
