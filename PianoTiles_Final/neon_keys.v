module neon_keys(
    input wire CLOCK_50,
    input wire [3:0] KEY,
    input wire [9:0] SW,
    output wire [9:0] LEDR,
    inout wire PS2_CLK, PS2_DAT,
    output wire [6:0] HEX0, HEX1, HEX2, HEX3,
    output wire [7:0] VGA_R, VGA_G, VGA_B,
    output wire VGA_HS, VGA_VS, VGA_BLANK_N, VGA_SYNC_N, VGA_CLK,
    input wire AUD_ADCDAT,
    inout wire AUD_BCLK, AUD_ADCLRCK, AUD_DACLRCK,
    output wire AUD_XCK, AUD_DACDAT,
    inout wire FPGA_I2C_SDAT,
    output wire FPGA_I2C_SCLK
);
    wire valid,enter; wire [1:0] lane,screen; wire selected;
    wire playing = (screen==2'd1);
    reg [1:0] key1_sync; reg key1_prev;
    wire start = enter | (key1_prev & ~key1_sync[1]);
    wire [3:0] active; wire [7:0] lanes,score; wire [35:0] ys;
    // Best final round score across both tracks, until KEY0 reset.
    reg [7:0] high_score;
    always @(posedge CLOCK_50 or negedge KEY[0]) begin
      if (!KEY[0]) high_score <= 0;
      else if ((screen == 2'd2 || screen == 2'd3) && score > high_score)
        high_score <= score;
    end
    wire [7:0] best = ((screen == 2'd2 || screen == 2'd3) && score > high_score) ? score : high_score;
    wire hit, wrong_key; wire [1:0] hit_lane;
    wire allowed,write_sample; wire [31:0] sample;
    always @(posedge CLOCK_50 or negedge KEY[0]) begin
      if(!KEY[0]) begin key1_sync<=3; key1_prev<=1; end
      else begin key1_sync<={key1_sync[0],KEY[1]}; key1_prev<=key1_sync[1]; end
    end
    ps2_lane_decoder kb(.clk(CLOCK_50),.resetn(KEY[0]),.ps2_clk(PS2_CLK),.ps2_dat(PS2_DAT),.valid(valid),.lane(lane),.last_code(),.enter(enter));
    song_game game(.clk(CLOCK_50),.resetn(KEY[0]),.start(start),.key_valid(valid),.key_lane(lane),.screen(screen),.selected(selected),.active(active),.lanes(lanes),.ys(ys),.score(score),.hit(hit),.hit_lane(hit_lane),.wrong_key(wrong_key));
    wire [8:0] draw_x;
    wire [7:0] draw_y;
    wire [8:0] draw_color;
    wire draw_write;
    game_renderer renderer(CLOCK_50,KEY[0],screen,selected,active,lanes,ys,score,best,draw_x,draw_y,draw_color,draw_write);
    // Original course VGA adapter: the only module driving the physical VGA pins.
    vga_adapter VGA(.resetn(KEY[0]),.clock(CLOCK_50),.color(draw_color),.x(draw_x),.y(draw_y),.write(draw_write),.VGA_R(VGA_R),.VGA_G(VGA_G),.VGA_B(VGA_B),.VGA_HS(VGA_HS),.VGA_VS(VGA_VS),.VGA_BLANK_N(VGA_BLANK_N),.VGA_SYNC_N(VGA_SYNC_N),.VGA_CLK(VGA_CLK));
    defparam VGA.RESOLUTION="320x240";
    defparam VGA.COLOR_DEPTH=9;
    defparam VGA.BACKGROUND_IMAGE="MIF/menu_320.mif";
    wire [3:0] tens = score >= 30 ? 4'd3 : score >= 20 ? 4'd2 : score >= 10 ? 4'd1 : 4'd0;
    wire [3:0] ones = score - tens*10;
    m2_hex_digit h0(ones,HEX0); m2_hex_digit h1(tens,HEX1);
    wire [3:0] best_tens = best >= 30 ? 4'd3 : best >= 20 ? 4'd2 : best >= 10 ? 4'd1 : 4'd0;
    wire [3:0] best_ones = best - best_tens*10;
    m2_hex_digit h2(best_ones,HEX2); m2_hex_digit h3(best_tens,HEX3);
    assign LEDR={playing,hit,active,2'b0,lane};
    hit_sound music(.clk(CLOCK_50),.resetn(KEY[0]),.screen(screen),.allowed(allowed),.hit(hit),.wrong_key(wrong_key),.lane(hit_lane),.write_sample(write_sample),.sample(sample));
    avconf #(.USE_MIC_INPUT(1)) avc(.CLOCK_50(CLOCK_50),.reset(~KEY[0]),.FPGA_I2C_SDAT(FPGA_I2C_SDAT),.FPGA_I2C_SCLK(FPGA_I2C_SCLK));
    Audio_Controller audio(.CLOCK_50(CLOCK_50),.reset(~KEY[0]),.clear_audio_in_memory(1'b0),.read_audio_in(1'b0),.clear_audio_out_memory(1'b0),.left_channel_audio_out(SW[0]?32'b0:sample),.right_channel_audio_out(SW[0]?32'b0:sample),.write_audio_out(write_sample),.AUD_ADCDAT(AUD_ADCDAT),.AUD_BCLK(AUD_BCLK),.AUD_ADCLRCK(AUD_ADCLRCK),.AUD_DACLRCK(AUD_DACLRCK),.audio_out_allowed(allowed),.AUD_XCK(AUD_XCK),.AUD_DACDAT(AUD_DACDAT));
endmodule
module m2_hex_digit(input [3:0] value,output reg [6:0] segments);
always @* case(value)
4'h0: segments=7'b1000000;
4'h1: segments=7'b1111001;
4'h2: segments=7'b0100100;
4'h3: segments=7'b0110000;
4'h4: segments=7'b0011001;
4'h5: segments=7'b0010010;
4'h6: segments=7'b0000010;
4'h7: segments=7'b1111000;
4'h8: segments=7'b0000000;
4'h9: segments=7'b0010000;
4'hA: segments=7'b0001000;
4'hB: segments=7'b0000011;
4'hC: segments=7'b1000110;
4'hD: segments=7'b0100001;
4'hE: segments=7'b0000110;
4'hF: segments=7'b0001110;
endcase
endmodule
