`default_nettype none
// One-tile rhythm-game logic. Fully synthesizable; easy to simulate separately.
module tile_game_core #(
    parameter integer STEP_CYCLES = 2500000, // 50 ms at 50 MHz
    parameter integer STEP_PIXELS = 4,
    parameter integer START_Y = 60,
    parameter integer LAST_Y = 250,
    parameter integer HIT_WINDOW_START = 222
)(
    input wire clk,
    input wire resetn,
    input wire key_valid,
    input wire [1:0] key_lane,
    output reg [1:0] tile_lane,
    output reg [8:0] tile_y,
    output reg [7:0] score,
    output reg hit_pulse
);
    reg [31:0] step_counter;
    always @(posedge clk or negedge resetn) begin
        if (!resetn) begin
            step_counter <= 0;
            tile_lane <= 0;
            tile_y <= START_Y;
            score <= 0;
            hit_pulse <= 0;
        end else begin
            hit_pulse <= 0;
            if (key_valid && (key_lane == tile_lane) &&
                (tile_y >= HIT_WINDOW_START) && (tile_y <= LAST_Y)) begin
                score <= score + 1'b1;
                hit_pulse <= 1;
                tile_lane <= tile_lane + 1'b1;
                tile_y <= START_Y;
                step_counter <= 0;
            end else if (step_counter >= STEP_CYCLES - 1) begin
                step_counter <= 0;
                if (tile_y + STEP_PIXELS > LAST_Y) begin
                    tile_y <= START_Y;
                    tile_lane <= tile_lane + 1'b1;
                end else begin
                    tile_y <= tile_y + STEP_PIXELS;
                end
            end else begin
                step_counter <= step_counter + 1'b1;
            end
        end
    end
endmodule
`default_nettype wire
