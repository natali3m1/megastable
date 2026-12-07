module vga (
    input  logic       clk,
    output logic       hsync, vsync, valid,
    output logic [9:0] row, col
);
    // Counter: col runs 0..799, row runs 0..524
    always_ff @(posedge clk) begin
        if (col == 799) begin
            col <= 0;
            if (row == 524) row <= 0;
            else            row <= row + 1;
        end else begin
            col <= col + 1;
        end
    end

    // Combinational outputs
    assign valid = (col < 640) && (row < 480);
    assign hsync = ~((col >= 656) && (col < 752));   // 640+16 to 640+16+96
    assign vsync = ~((row >= 490) && (row < 492));   // 480+10 to 480+10+2
endmodule
