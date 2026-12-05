// Timer from Milestone 1 report; same counter and pulse behaviour.
module tile_timer(clk, reset_n, move_tick);
  parameter TICKS_PER_MOVE = 25000000;
  input wire clk, reset_n;
  output reg move_tick;
  reg [24:0] count;
  always @(posedge clk) begin
    if (!reset_n) begin count <= 0; move_tick <= 0; end
    else if (count == TICKS_PER_MOVE - 1) begin count <= 0; move_tick <= 1; end
    else begin count <= count + 1'b1; move_tick <= 0; end
  end
endmodule
