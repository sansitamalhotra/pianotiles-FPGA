`default_nettype none
// PS/2 set-2 make-code decoder: A=1C, S=1B, D=23, F=2B.
// Handles the F0 release prefix; keypress events pulse valid for one 50 MHz cycle.
module ps2_lane_decoder(
    input wire clk,
    input wire resetn,
    input wire ps2_clk,
    input wire ps2_dat,
    output reg valid,
    output reg [1:0] lane,
    output reg [7:0] last_code,
    output reg enter
);
    reg [2:0] clock_sync;
    reg [2:0] data_sync;
    reg [3:0] bit_index;
    reg [10:0] packet;
    reg release_pending;
    reg [4:0] held;
    wire fall_edge = (clock_sync[2:1] == 2'b10);

    always @(posedge clk or negedge resetn) begin
        if (!resetn) begin
            clock_sync <= 3'b111;
            data_sync <= 3'b111;
            bit_index <= 0;
            packet <= 0;
            release_pending <= 0;
            held <= 0;
            valid <= 0;
            enter <= 0;
            lane <= 0;
            last_code <= 0;
        end else begin
            clock_sync <= {clock_sync[1:0], ps2_clk};
            data_sync <= {data_sync[1:0], ps2_dat};
            valid <= 0;
            enter <= 0;
            if (fall_edge) begin
                packet[bit_index] <= data_sync[2];
                if (bit_index == 10) begin
                    bit_index <= 0;
                    // Start=0, stop=1, data+parity must have odd parity.
                    if ((packet[0] == 1'b0) && (data_sync[2] == 1'b1) &&
                        ((^packet[9:1]) == 1'b1)) begin
                        last_code <= packet[8:1];
                        if (packet[8:1] == 8'hF0) begin
                            release_pending <= 1;
                        end else begin
                            case (packet[8:1])
                                8'h1C: begin
                                    if (release_pending) held[0] <= 0;
                                    else if (!held[0]) begin held[0] <= 1; lane <= 0; valid <= 1; end
                                end
                                8'h1B: begin
                                    if (release_pending) held[1] <= 0;
                                    else if (!held[1]) begin held[1] <= 1; lane <= 1; valid <= 1; end
                                end
                                8'h23: begin
                                    if (release_pending) held[2] <= 0;
                                    else if (!held[2]) begin held[2] <= 1; lane <= 2; valid <= 1; end
                                end
                                8'h2B: begin
                                    if (release_pending) held[3] <= 0;
                                    else if (!held[3]) begin held[3] <= 1; lane <= 3; valid <= 1; end
                                end
                                8'h5A: begin
                                    if (release_pending) held[4] <= 0;
                                    else if (!held[4]) begin held[4] <= 1; enter <= 1; end
                                end
                                default: ;
                            endcase
                            release_pending <= 0;
                        end
                    end
                end else bit_index <= bit_index + 1'b1;
            end
        end
    end
endmodule
`default_nettype wire
