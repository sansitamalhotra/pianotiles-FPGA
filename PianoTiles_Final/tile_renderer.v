`default_nettype none
// VGA pixel-memory writer: one 80x120 rectangle over four SOLID coloured lanes.
// Resets by clearing the four playable lane areas, since a VGA adapter reset
// DOES NOT reload the initial background MIF into the RAM.
module tile_renderer(
    input wire clk,
    input wire resetn,
    input wire [1:0] target_lane,
    input wire [8:0] target_y,
    output reg [9:0] pixel_x,
    output reg [8:0] pixel_y,
    output reg [8:0] pixel_color,
    output reg pixel_write
);
    localparam [8:0] LANE_COLOR = 9'h08B; // #563477 quantized to 3b/channel
    localparam [8:0] TILE_COLOR = 9'h1F7; // pale lavender 7/6/7
    localparam [8:0] EDGE_COLOR = 9'h1FF; // white border
    localparam INIT = 0, DRAW = 1, IDLE = 2, ERASE = 3;
    reg [1:0] state;
    reg [1:0] clear_lane;
    reg [6:0] clear_x;
    reg [8:0] clear_y;
    reg [6:0] tile_px;
    reg [6:0] tile_py;
    reg [1:0] prev_lane, next_lane;
    reg [8:0] prev_y, next_y;
    function [9:0] lane_x;
        input [1:0] n;
        begin
            case(n)
                2'd0: lane_x=10'd82;
                2'd1: lane_x=10'd204;
                2'd2: lane_x=10'd326;
                default: lane_x=10'd448;
            endcase
        end
    endfunction

    // Pixel output is combinational from FSM and the counters.
    always @(*) begin
        pixel_write = 1'b0;
        pixel_x = 0;
        pixel_y = 0;
        pixel_color = LANE_COLOR;
        case (state)
            INIT: begin
                pixel_write = 1'b1;
                pixel_x = lane_x(clear_lane) + clear_x;
                pixel_y = clear_y;
                pixel_color = LANE_COLOR;
            end
            DRAW: begin
                pixel_write = 1'b1;
                pixel_x = lane_x(next_lane) + 10'd15 + tile_px;
                pixel_y = next_y + tile_py;
                pixel_color = (tile_px < 3 || tile_px >= 77 ||
                               tile_py < 3 || tile_py >= 117)
                                 ? EDGE_COLOR : TILE_COLOR;
            end
            ERASE: begin
                pixel_write = 1'b1;
                pixel_x = lane_x(prev_lane) + 10'd15 + tile_px;
                pixel_y = prev_y + tile_py;
                pixel_color = LANE_COLOR;
            end
            default: ;
        endcase
    end

    always @(posedge clk or negedge resetn) begin
        if (!resetn) begin
            state <= INIT;
            clear_lane <= 0;
            clear_x <= 0;
            clear_y <= 50;
            tile_px <= 0;
            tile_py <= 0;
            next_lane <= 0;
            next_y <= 60;
            prev_lane <= 0;
            prev_y <= 60;
        end else begin
            case (state)
                INIT: begin
                    if (clear_x == 109) begin
                        clear_x <= 0;
                        if (clear_y == 375) begin
                            clear_y <= 50;
                            if (clear_lane == 3) begin
                                next_lane <= target_lane;
                                next_y <= target_y;
                                tile_px <= 0;
                                tile_py <= 0;
                                state <= DRAW;
                            end else clear_lane <= clear_lane + 1'b1;
                        end else clear_y <= clear_y + 1'b1;
                    end else clear_x <= clear_x + 1'b1;
                end
                IDLE: begin
                    if (target_lane != prev_lane || target_y != prev_y) begin
                        next_lane <= target_lane;
                        next_y <= target_y;
                        tile_px <= 0;
                        tile_py <= 0;
                        state <= ERASE;
                    end
                end
                DRAW, ERASE: begin
                    if (tile_px == 79) begin
                        tile_px <= 0;
                        if (tile_py == 119) begin
                            tile_py <= 0;
                            if (state == ERASE) state <= DRAW;
                            else begin
                                prev_lane <= next_lane;
                                prev_y <= next_y;
                                state <= IDLE;
                            end
                        end else tile_py <= tile_py + 1'b1;
                    end else tile_px <= tile_px + 1'b1;
                end
                default: state <= INIT;
            endcase
        end
    end
endmodule
`default_nettype wire
