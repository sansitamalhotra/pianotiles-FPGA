`default_nettype none
// Four independent tile slots, each with a lane, Y, and speed.
// LFSR (x^16 + x^14 + x^13 + x^11 + 1) picks deterministic pseudo-random lanes.
module tile_game_core_m2 #(
    parameter integer STEP_CYCLES=1000000, // 20 ms at 50MHz
    parameter integer SPAWN_STEPS=15       // one spawn attempt every 0.3 seconds
)(
    input wire clk, resetn,
    input wire key_valid,
    input wire [1:0] key_lane,
    output reg [3:0] active,
    output reg [7:0] lanes,
    output reg [35:0] ys,
    output reg [7:0] speeds,
    output reg [7:0] score,
    output reg hit_pulse,
    output reg [1:0] hit_lane
);
    wire move_tick;
    tile_timer #(.TICKS_PER_MOVE(STEP_CYCLES)) timer0 (.clk(clk), .reset_n(resetn), .move_tick(move_tick));
    reg [15:0] spawn_count;
    reg [15:0] lfsr;
    wire feedback = lfsr[15] ^ lfsr[13] ^ lfsr[12] ^ lfsr[10];
    reg found;
    reg lane_clear;
    reg [1:0] free_slot;
    reg found_hit;
    reg [1:0] chosen_hit;
    integer j, k;
    // First unused slot; prefer same lane and closest-to-bottom tile for a hit.
    always @(*) begin
        found=1'b0;
        lane_clear=1'b1;
        free_slot=2'd0;
        found_hit=1'b0;
        chosen_hit=2'd0;
        for (k=0;k<4;k=k+1) begin
            if (active[k] && lanes[k*2 +: 2]==lfsr[1:0] && ys[k*9 +: 9]<9'd125) lane_clear=1'b0;
            if (!found && !active[k]) begin
                found=1'b1;
                free_slot=k;
            end
            if (key_valid && active[k] && lanes[k*2 +: 2]==key_lane &&
                ys[k*9 +: 9]<=9'd375) begin
                if (!found_hit || (ys[k*9 +: 9] > ys[chosen_hit*9 +: 9])) begin
                    found_hit=1'b1;
                    chosen_hit=k;
                end
            end
        end
    end
    always @(posedge clk or negedge resetn) begin
        if (!resetn) begin
            active<=4'b0000;
            lanes<=8'd0;
            ys<=36'd0;
            speeds<=8'd0;
            score<=8'd0;
            hit_pulse<=1'b0;
            hit_lane<=2'd0;
            spawn_count<=SPAWN_STEPS-1;
            lfsr<=16'hACE1;
        end else begin
            hit_pulse<=1'b0;
            if (key_valid && found_hit) begin
                active[chosen_hit]<=1'b0;
                score<=score+1'b1;
                hit_pulse<=1'b1;
                hit_lane<=key_lane;
            end
            if (move_tick) begin
                if (spawn_count==SPAWN_STEPS-1) begin
                    spawn_count<=0;
                    lfsr<={lfsr[14:0],feedback};
                    if (found && lane_clear) begin
                        active[free_slot]<=1'b1;
                        lanes[free_slot*2 +: 2]<=lfsr[1:0];
                        ys[free_slot*9 +: 9]<=9'd50;
                        speeds[free_slot*2 +: 2]<=lfsr[3:2];
                    end
                end else spawn_count<=spawn_count+1'b1;
                for (j=0;j<4;j=j+1) begin
                    if (active[j] && !(key_valid && found_hit && chosen_hit==j)) begin
                        if (ys[j*9 +: 9] >= 9'd376)
                            active[j]<=1'b0;
                        else
                            ys[j*9 +: 9]<=ys[j*9 +: 9]+9'd4+({7'd0,speeds[j*2 +: 2]}<<1);
                    end
                end
            end
        end
    end
endmodule
`default_nettype wire
