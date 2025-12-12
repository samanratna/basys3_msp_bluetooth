`timescale 1ns/1ps
module baud_generator (
  input wire clk,
  output reg pulse = 1'b0
);
  localparam integer DIVIDER = 868;         // 1MHz / 115200 baud rate
  reg [31:0] counter = 32'd0;
  
  always @(posedge clk) begin
    if (counter == DIVIDER-1) begin
      counter <= 32'd0;
      pulse <= 1'b1;
    end else begin
      counter <= counter + 32'd1;
      pulse <= 1'b0;
    end
  end
endmodule