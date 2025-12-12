`timescale 1ns/1ps


module top_module(
  input wire sys_clk,
  input wire btn_left, btn_up, btn_right, btn_down,     // Buttons for RGB and Off input
  input wire rx_in,
  output wire tx_out,
  output reg [3:0] led_out = 4'b0000                    // LD 0-3 for uart_receive
);

  // Initialize baud rate here
  wire baud_pulse;
  baud_generator baud_inst (
    .clk(sys_clk),
    .pulse(baud_pulse)
  );
  
  // implement one-shot pulse for the buttons
  wire pulse_left, pulse_up, pulse_right, pulse_down;
  btn_sync pulse_left_inst (.clk(sys_clk), .btn_in(btn_left), .out_pulse(pulse_left));
  btn_sync pulse_up_inst (.clk(sys_clk), .btn_in(btn_up), .out_pulse(pulse_up));
  btn_sync pulse_right_inst (.clk(sys_clk), .btn_in(btn_right), .out_pulse(pulse_right));
  btn_sync pulse_down_inst (.clk(sys_clk), .btn_in(btn_down), .out_pulse(pulse_down));
  
 
  // Instantiate uart_transmit here
  reg tx_trigger = 1'b0;
  reg [7:0] tx_byte = 8'h00;
  wire tx_active;
  uart_transmitter tx_inst (
    .clk(sys_clk),
    .pulse(baud_pulse),
    .trigger(tx_trigger),
    .byte_in(tx_byte),
    .tx(tx_out),
    .active(tx_active)
  );
  
  // Instantiate uart_receive here
  wire [7:0] rx_byte;
  wire rx_complete;
  uart_receiver rx_inst (
    .clk(sys_clk),
    .rx(rx_in),
    .data_out(rx_byte),
    .complete(rx_complete)
  );

    // Transmit R/G/B/O on button press
    always @(posedge sys_clk) begin
        tx_trigger <= 1'b0;                 // default set to 0

        if (pulse_left && !tx_active) begin
            tx_byte    <= 8'd82;            // 'R' value in ASCII
            tx_trigger <= 1'b1;
        end
        else if (pulse_up && !tx_active) begin
            tx_byte    <= 8'd71;            // 'G' val inASCII
            tx_trigger <= 1'b1;
        end
        else if (pulse_right && !tx_active) begin
            tx_byte    <= 8'd66;            // 'B' value in ASCII
            tx_trigger <= 1'b1;
        end
        else if (pulse_down && !tx_active) begin
            tx_byte    <= 8'd79;            // 'O' value in ASCII
            tx_trigger <= 1'b1;
        end
    end
  
  // receive either 1 or 0 from MSP board, and channel this to leds LD 0-3
  always @(posedge sys_clk) begin
    if (rx_complete) begin
      if (rx_byte == "1")
        led_out <= 4'b1111;
      else if (rx_byte == "0")
        led_out <= 4'b0000;
    end
  end
endmodule