module topvga (
    input  logic       clk,        // 12 MHz via pin 20
    output logic       pll_test,
    output logic       hsync, vsync,
    output logic [5:0] rgb
);
    logic pix_clk, valid;
    logic [9:0] row, col;

    mypll pll_inst (.clock_in(clk), .clock_out(pix_clk), .locked());

    vga vga_inst (.clk(pix_clk), .hsync, .vsync, .valid, .row, .col);

    pattern_gen pg (.valid, .row, .col, .rgb);

    assign pll_test = pix_clk;
endmodule
