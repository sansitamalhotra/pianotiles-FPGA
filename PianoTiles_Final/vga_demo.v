`default_nettype none
// ECE241 Piano Tiles milestone 1: VGA background + moving tile + PS/2 keys.
// KEY0 active-low RESET. The demo begins automatically; KEY1 reserved for future menu.
module vga_demo (
    input wire CLOCK_50,
    input wire [3:0] KEY,
    input wire [9:0] SW,
    output wire [9:0] LEDR,
    inout wire PS2_CLK,
    inout wire PS2_DAT,
    output wire [6:0] HEX0,
    output wire [6:0] HEX1,
    output wire [7:0] VGA_R, VGA_G, VGA_B,
    output wire VGA_HS, VGA_VS, VGA_BLANK_N, VGA_SYNC_N, VGA_CLK
);
    wire key_valid;
    wire [1:0] key_lane;
    wire [7:0] last_code;
    wire [1:0] tile_lane;
    wire [8:0] tile_y;
    wire [7:0] score;
    wire hit_pulse;
    wire [9:0] draw_x;
    wire [8:0] draw_y;
    wire [8:0] draw_color;
    wire draw_write;

    ps2_lane_decoder keyboard (
        .clk(CLOCK_50), .resetn(KEY[0]),
        .ps2_clk(PS2_CLK), .ps2_dat(PS2_DAT),
        .valid(key_valid), .lane(key_lane), .last_code(last_code)
    );
    tile_game_core game (
        .clk(CLOCK_50), .resetn(KEY[0]),
        .key_valid(key_valid), .key_lane(key_lane),
        .tile_lane(tile_lane), .tile_y(tile_y),
        .score(score), .hit_pulse(hit_pulse)
    );
    tile_renderer renderer (
        .clk(CLOCK_50), .resetn(KEY[0]),
        .target_lane(tile_lane), .target_y(tile_y),
        .pixel_x(draw_x), .pixel_y(draw_y),
        .pixel_color(draw_color), .pixel_write(draw_write)
    );

    // Debug: low LEDs show last recognized key, upper LEDs show tile lane.
    // Score is displayed as two hex digits on HEX1 and HEX0.
    reg [3:0] last_key_led;
    reg hit_seen;
    always @(posedge CLOCK_50 or negedge KEY[0]) begin
        if (!KEY[0]) begin
            last_key_led <= 0;
            hit_seen <= 0;
        end else begin
            if (key_valid) last_key_led <= (4'b0001 << key_lane);
            if (hit_pulse) hit_seen <= 1'b1;
        end
    end
    assign LEDR = {hit_seen, 3'b000, tile_lane, last_key_led};
    hex_digit h0(score[3:0], HEX0);
    hex_digit h1(score[7:4], HEX1);

    vga_adapter VGA (
        .resetn(KEY[0]), .clock(CLOCK_50),
        .color(draw_color), .x(draw_x), .y(draw_y), .write(draw_write),
        .VGA_R(VGA_R), .VGA_G(VGA_G), .VGA_B(VGA_B),
        .VGA_HS(VGA_HS), .VGA_VS(VGA_VS),
        .VGA_BLANK_N(VGA_BLANK_N), .VGA_SYNC_N(VGA_SYNC_N), .VGA_CLK(VGA_CLK)
    );
    defparam VGA.RESOLUTION = "640x480";
    defparam VGA.COLOR_DEPTH = 9;
    defparam VGA.BACKGROUND_IMAGE = "./MIF/piano_tiles_solid_640_9.mif";
endmodule

module hex_digit(input wire [3:0] value, output reg [6:0] segments);
    always @(*) begin
        case(value) // DE1-SoC active-low segments (abcdefg)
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
            default: segments=7'b0001110;
        endcase
    end
endmodule
`default_nettype wire
