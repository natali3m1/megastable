
module vga_controller (
    input logic clk,
    input logic reset,

    output logic [9:0] pixel_x,
    output logic [9:0] pixel_y,

    output logic video_active,
    output logic frame_tick,

    output logic hsync,
    output logic vsync
);

    logic pix_clk;
    logic pll_locked;

    logic [9:0] col;
    logic [9:0] row;

    // ==========================================
    // 1. PLL
    // ==========================================

    mypll pll_inst (
        .clock_in(clk),
        .clock_out(pix_clk),
        .locked(pll_locked)
    );

    // ==========================================
    // 2. VGA COUNTERS
    // ==========================================

    always_ff @(posedge pix_clk) begin

        if (reset || !pll_locked) begin
            col <= 0;
            row <= 0;
        end

        else begin

            if (col == 799) begin
                col <= 0;

                if (row == 524)
                    row <= 0;
                else
                    row <= row + 1;

            end

            else begin
                col <= col + 1;
            end

        end
    end

    // ==========================================
    // 3. PIXEL COORDINATES
    // ==========================================

    assign pixel_x = col;
    assign pixel_y = row;

    // ==========================================
    // 4. ACTIVE VIDEO
    // ==========================================

    assign video_active =
        (col < 640) &&
        (row < 480);

    // ==========================================
    // 5. FRAME TICK
    // ==========================================

    // One clock pulse at the end of each frame
    assign frame_tick =
        (col == 799) &&
        (row == 524);

    // ==========================================
    // 6. SYNC SIGNALS
    // ==========================================

    assign hsync =
        ~((col >= 656) && (col < 752));

    assign vsync =
        ~((row >= 490) && (row < 492));

endmodule


// ==============================================
// INTERNAL HELPER: PLL
// ==============================================

module mypll (
    input logic clock_in,
    output logic clock_out,
    output logic locked
);

    SB_PLL40_CORE #(
        .FEEDBACK_PATH("SIMPLE"),
        .DIVR(4'b0000),
        .DIVF(7'b1000010),
        .DIVQ(3'b101),
        .FILTER_RANGE(3'b001)
    ) uut (
        .LOCK(locked),
        .RESETB(1'b1),
        .BYPASS(1'b0),
        .REFERENCECLK(clock_in),
        .PLLOUTCORE(clock_out)
    );

endmodule
