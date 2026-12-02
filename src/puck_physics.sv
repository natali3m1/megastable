module puck_physics #(
    parameter int SCREEN_WIDTH = 640,
    parameter int SCREEN_HEIGHT = 480,
    parameter int FRAC_BITS = 4
)(
    input logic clk,
    input logic reset,
    input logic frame_tick,
    input logic play_en,
    input logic puck_reset,
    input logic serve_player,
    input logic collision_valid,
    input logic signed [9:0] new_vx,
    input logic signed [9:0] new_vy,

    output logic signed [10:0] puck_x,
    output logic signed [10:0] puck_y,
    output logic signed [9:0] puck_vx,
    output logic signed [9:0] puck_vy
);
localparam xp1 = 3*SCREEN_WIDTH/8;
localparam xp2 = 5*SCREEN_WIDTH/8;
localparam yboth = SCREEN_HEIGHT/2;


logic signed [10 + FRAC_BITS:0] puck_x_fixed;
logic signed [10 + FRAC_BITS:0] puck_y_fixed;


always_ff @(posedge clk) begin
    if (reset) begin
        puck_x_fixed <= xp1 << FRAC_BITS;
        puck_y_fixed <= yboth << FRAC_BITS;
        puck_vx <= '0;
        puck_vy <= '0;
    end
    else if (puck_reset) begin
        puck_y_fixed <= yboth << FRAC_BITS;
        puck_vx <= '0;
        puck_vy <= '0;

        if (serve_player)
            puck_x_fixed <= xp2 << FRAC_BITS;
        else
            puck_x_fixed <= xp1 << FRAC_BITS;
    end
    else if (frame_tick && play_en) begin
        if (collision_valid) begin
            puck_x_fixed <= puck_x_fixed + new_vx;
            puck_y_fixed <= puck_y_fixed + new_vy;
            puck_vx <= new_vx;
            puck_vy <= new_vy;
        end
        else begin
            puck_x_fixed <= puck_x_fixed + puck_vx;
            puck_y_fixed <= puck_y_fixed + puck_vy;
        end
    end
end

assign puck_x = puck_x_fixed >>> FRAC_BITS;
assign puck_y = puck_y_fixed >>> FRAC_BITS;


endmodule
