`timescale 1ns/1ps
module uart_transmitter (
    input  wire       clk,
    input  wire       pulse,        // baud tick (one pulse per bit)
    input  wire       trigger,      // one-clock pulse to start transmission
    input  wire [7:0] byte_in,
    output reg        tx = 1'b1,
    output reg        active = 1'b0
);
    // States defination
    localparam [1:0]
        S_IDLE  = 2'd0,
        S_START = 2'd1,
        S_DATA  = 2'd2,
        S_STOP  = 2'd3;

    reg [1:0] state = S_IDLE;
    reg [7:0] shift_reg = 8'h00;
    reg [2:0] bit_count = 3'd0;     // 0 to 7 bits

    always @(posedge clk) begin
        case (state)
            // waiting to initiate transmit (ideally setting to 1)
            S_IDLE: begin
                tx <= 1'b1;
                active <= 1'b0;
                if (trigger) begin
                    shift_reg <= byte_in;
                    bit_count <= 0;
                    active    <= 1'b1;
                    state     <= S_START;
                end
            end

            // set start bit to 0 to begin uart transmit
            S_START: if (pulse) begin
                tx    <= 1'b0;          // start bit
                state <= S_DATA;
            end

            S_DATA: if (pulse) begin
                tx <= shift_reg[0];         // send LSB first always
                shift_reg <= shift_reg >> 1;
                if (bit_count == 7) begin
                    state <= S_STOP;
                end else begin
                    bit_count <= bit_count + 1;
                end
            end

            // 1 indicating stop bit
            S_STOP: if (pulse) begin
                tx    <= 1'b1;              // setting stop bit
                state <= S_IDLE;
            end

            default: state <= S_IDLE;
        endcase
    end
endmodule