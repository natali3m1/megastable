module nes_controller #(
    input logic clk, 
    input logic reset, 
    input logic nes_data,
    output logic nes_clk, 
    output logic nes_latch, 
    output logic [7:0] buttons
);

// for reading the data at 48 MHz
localparam int POLL_CYCLES = 48000;

// to hold the latch high for this long
localparam int LATCH_CYCLES = 576;

// how long to let the data settle before reading the data
localparam int SETTLE_CYCLES = 96;

// how long the clock is either HIGH or LOW
localparam int HALF_PERIOD_CYCLES = 288;

// internal registers 
// these are the 6 states for the Finite State Machine 

typedef enum logic [2:0] {
    IDLE,
    LATCH,
    SETTLE,
    SAMPLE,
    CLOCK_HIGH,
    CLOCK_LOW
} state_t;

state_t state;

logic [31:0] timer;
logic [2:0] bit_count;
logic [7:0] shift_reg;

logic data_meta;
logic data_sync;

// synchronizer
always_ff @(posedge clk) begin
    if (reset) begin
        data_meta <= 1'b1;
        data_sync <= 1'b1;
    end
// on every clock edge, data_meta captures the current data and data_sync captures the previous data of data_meta
    else begin
        data_meta <= nes_data;
        data_sync <= data_meta;
    end
end

// Main controller FSM
always_ff @(posedge clk) begin
    // when we reset set everything to a known value
    if (reset) begin
        state <= IDLE;
        timer <= 0;
        bit_count <= 0;
        shift_reg <= 8'b11111111;
        buttons <= 8'b11111111;
        nes_latch <= 0;
        nes_clk <= 1;
    end
    else begin
        case (state)
        // state 1 (waiting until its time to read the controller)
            IDLE: begin
                nes_latch <= 0;
                nes_clk <= 1;
                // this checks it has waited enough cycles
                if (timer == POLL_CYCLES - 1) begin
                    // reset the timer and moves on to the next state 
                    timer <= 0;
                    state <= LATCH;
                end
                else timer <= timer + 1'b1;
            end

            // state 2 (tell the controller to capture the buttons states)
            LATCH: begin
                nes_latch <= 1;
                nes_clk <= 1;
                // wait
                if (timer == LATCH_CYCLES - 1) begin
                    timer <= 0;
                    nes_latch <= 0;
                    nes_clk <= 0;
                    // move on to the next state
                    state <= SETTLE;
                end
                else timer <= timer + 1'b1;
            end

            // state 3 (letting the data settle before reading the data)
            SETTLE: begin
                nes_latch <= 0;
                nes_clk <= 0;
                // wait 
                if (timer == SETTLE_CYCLES - 1) begin
                    timer <= 0;
                    bit_count <= 0;
                    // move to next state 
                    state <= SAMPLE;
                end
                else timer <= timer + 1'b1;
            end

            // read the current bit, save it, and then after the 8 bits, update the button output
            SAMPLE: begin
                // saves the data in the correct bit of the shift register 
                shift_reg[bit_count] <= data_sync;
                // when we reach the 7th bit we save that in buttons
                if (bit_count == 3'd7)
                    buttons <= {data_sync, shift_reg[6:0]};
                timer <= 0;
                // move on to the next state 
                state <= CLOCK_HIGH;
            end

            // Hold nes_clk high for half the period
            CLOCK_HIGH: begin
                nes_clk <= 1;
                // wait 
                if (timer == HALF_PERIOD_CYCLES - 1) begin
                    timer <= 0;
                    state <= CLOCK_LOW;
                end
                // move on to next state
                else timer <= timer + 1'b1;
            end

            // 
            CLOCK_LOW: begin
                nes_clk <= 0;
                // wait 
                if (timer == HALF_PERIOD_CYCLES - 1) begin
                    timer <= 0;
                    // if we have read all 8 buttons then go back to IDLE
                    if (bit_count == 3'd7)
                        state <= IDLE;
                    // if we haven't, then increase the bit count by 1 
                    else begin
                        bit_count <= bit_count + 1'b1;
                        state <= SAMPLE;
                    end
                end
                else timer <= timer + 1'b1;
            end

            default: begin
                state <= IDLE;
                timer <= 0;
                bit_count <= 0;
                nes_latch <= 0;
                nes_clk <= 1;
            end
        endcase
    end
end

endmodule

