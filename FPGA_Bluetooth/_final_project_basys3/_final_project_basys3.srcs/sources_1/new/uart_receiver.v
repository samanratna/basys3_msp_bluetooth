`timescale 1ns/1ps
module uart_receiver (
    input  wire       clk,
    input  wire       rx,
    output reg  [7:0] data_out = 8'h00,
    output reg        complete  = 1'b0
);
    localparam integer CLK_PER_BIT = 868;            // 100 MHz / 115200
    localparam integer HALF_BIT    = CLK_PER_BIT / 2;

    // Synchronizer reg
    reg [1:0] rx_sync = 2'b11;
    always @(posedge clk) rx_sync <= {rx_sync[0], rx};

    wire rx_clean = rx_sync[1];

    // FSM states
    localparam [2:0]
        S_IDLE  = 3'd0,
        S_START = 3'd1,
        S_DATA  = 3'd2,
        S_STOP  = 3'd3;

    reg [2:0]  state = S_IDLE;
    reg [9:0]  bit_timer = 0;        // counts clock cycles inside a bit
    reg [2:0]  bit_count = 0;        // 0 to 7 ? how many data bits received?
    reg [7:0]  shift_reg = 8'h00;

    always @(posedge clk) begin
        complete <= 1'b0;

        case (state)
            // waiting for new data reception
            S_IDLE: begin
                bit_timer <= 0;
                bit_count <= 0;
                if (rx_clean == 1'b0) begin
                    state <= S_START;
                end
            end

            // wait for middle of the start bit
            S_START: begin                       
                if (bit_timer == HALF_BIT) begin
                    if (rx_clean == 1'b0) begin
                        state     <= S_DATA;
                        bit_timer <= 0;
                    end else begin
                        state <= S_IDLE;
                    end
                end else begin
                    bit_timer <= bit_timer + 1;
                end
            end

            // receive and load bit by bit, startingfrom LSB
            S_DATA: begin
                if (bit_timer == CLK_PER_BIT-1) begin
                    bit_timer         <= 0;
                    shift_reg         <= {rx_clean, shift_reg[7:1]};  // LSB first
                    if (bit_count == 7) begin
                        state     <= S_STOP;
                        data_out  <= {rx_clean, shift_reg[7:1]};
                    end else begin
                        bit_count <= bit_count + 1;
                    end
                end else begin
                    bit_timer <= bit_timer + 1;
                end
            end

            // End of bit shift, and state transitionto IDLE again
            S_STOP: begin
                if (bit_timer == CLK_PER_BIT-1) begin
                    state    <= S_IDLE;
                    complete <= 1'b1;
                end else begin
                    bit_timer <= bit_timer + 1;
                end
            end

            default: 
                state <= S_IDLE;
        endcase
    end
endmodule