`timescale 1ns/1ps

// one shot pulse for input buttons RGB, and off
module btn_sync(
  input wire clk,
  input wire btn_in,
  output wire out_pulse
);
  reg [2:0] sync_chain = 3'b111;
  always @(posedge clk) begin
    sync_chain <= {sync_chain[1:0], btn_in};
  end
  assign out_pulse = sync_chain[2] & ~sync_chain[1];
endmodule

