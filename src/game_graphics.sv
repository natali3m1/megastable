module game_graphics #(
    parameter int PADDLE_SIZE_NORMAL = 48,
    parameter int PADDLE_SIZE_SMALL = 32,
    parameter int PUCK_SIZE = 16
)(
    input logic [10:0] pixel_x,
    input logic [10:0] pixel_y,

    input logic [10:0] p1_x,
    input logic [10:0] p1_y,

    input logic [10:0] p2_x,
    input logic [10:0] p2_y,

    input logic [10:0] puck_x,
    input logic [10:0] puck_y,

    input logic [1:0] level,
    input logic [2:0] game_state,

    output logic [2:0] rgb_game
);

    localparam logic [2:0] PLAY = 3'b001;

    // ==========================================
    // 1. IMAGE PIXELS
    // ==========================================

    logic [3:0] table_pixel;
    logic [3:0] p1_pixel;
    logic [3:0] p2_pixel;
    logic [3:0] puck_pixel;

    // ==========================================
    // 2. PADDLE SIZE
    // ==========================================

    logic [9:0] paddle_size;

    always_comb begin
        if (level == 2'b11)
            paddle_size = PADDLE_SIZE_SMALL;
        else
            paddle_size = PADDLE_SIZE_NORMAL;
    end

    // ==========================================
    // 3. SPRITE COORDINATES
    // ==========================================

    integer signed px, py;

    integer signed p1_left, p1_top;
    integer signed p2_left, p2_top;
    integer signed puck_left, puck_top;

    logic [9:0] p1_local_x, p1_local_y;
    logic [9:0] p2_local_x, p2_local_y;
    logic [9:0] puck_local_x, puck_local_y;

    logic p1_inside, p2_inside, puck_inside;

    // ==========================================
    // 4. POSITION CALCULATIONS
    // ==========================================

    always_comb begin

        px = pixel_x;
        py = pixel_y;

        p1_left = $signed({1'b0,p1_x}) - paddle_size/2;
        p1_top  = $signed({1'b0,p1_y}) - paddle_size/2;

        p2_left = $signed({1'b0,p2_x}) - paddle_size/2;
        p2_top  = $signed({1'b0,p2_y}) - paddle_size/2;

        puck_left = $signed({1'b0,puck_x}) - PUCK_SIZE/2;
        puck_top  = $signed({1'b0,puck_y}) - PUCK_SIZE/2;

        // Check sprite boundaries

        p1_inside =
            (px >= p1_left) &&
            (px < p1_left + paddle_size) &&
            (py >= p1_top) &&
            (py < p1_top + paddle_size);

        p2_inside =
            (px >= p2_left) &&
            (px < p2_left + paddle_size) &&
            (py >= p2_top) &&
            (py < p2_top + paddle_size);

        puck_inside =
            (px >= puck_left) &&
            (px < puck_left + PUCK_SIZE) &&
            (py >= puck_top) &&
            (py < puck_top + PUCK_SIZE);

        // Default local coordinates

        p1_local_x = 0;
        p1_local_y = 0;

        p2_local_x = 0;
        p2_local_y = 0;

        puck_local_x = 0;
        puck_local_y = 0;

        // Convert to sprite coordinates

        if (p1_inside) begin
            p1_local_x = ((px-p1_left)*48)/paddle_size;
            p1_local_y = ((py-p1_top)*48)/paddle_size;
        end

        if (p2_inside) begin
            p2_local_x = ((px-p2_left)*48)/paddle_size;
            p2_local_y = ((py-p2_top)*48)/paddle_size;
        end

        if (puck_inside) begin
            puck_local_x = px-puck_left;
            puck_local_y = py-puck_top;
        end

    end

    // ==========================================
    // 5. IMAGE MEMORY
    // ==========================================

    sprite_rom #(
        .WIDTH(640),
        .HEIGHT(480),
        .FILE_NAME("table.mem")
    ) table_rom (
        .x(pixel_x),
        .y(pixel_y),
        .pixel(table_pixel)
    );

    sprite_rom #(
        .WIDTH(48),
        .HEIGHT(48),
        .FILE_NAME("player1.mem")
    ) player1_rom (
        .x(p1_local_x),
        .y(p1_local_y),
        .pixel(p1_pixel)
    );

    sprite_rom #(
        .WIDTH(48),
        .HEIGHT(48),
        .FILE_NAME("player2.mem")
    ) player2_rom (
        .x(p2_local_x),
        .y(p2_local_y),
        .pixel(p2_pixel)
    );

    sprite_rom #(
        .WIDTH(16),
        .HEIGHT(16),
        .FILE_NAME("puck.mem")
    ) puck_rom (
        .x(puck_local_x),
        .y(puck_local_y),
        .pixel(puck_pixel)
    );

    // ==========================================
    // 6. DRAW GRAPHICS
    // ==========================================

    always_comb begin

        // Table background
        rgb_game = table_pixel[2:0];

        // Draw moving objects during PLAY
        if (game_state == PLAY) begin

            if (p1_inside && p1_pixel[3])
                rgb_game = p1_pixel[2:0];

            if (p2_inside && p2_pixel[3])
                rgb_game = p2_pixel[2:0];

            if (puck_inside && puck_pixel[3])
                rgb_game = puck_pixel[2:0];

        end

    end

endmodule


// ==============================================
// INTERNAL HELPER: SPRITE ROM
// ==============================================

module sprite_rom #(
    parameter int WIDTH = 640,
    parameter int HEIGHT = 480,
    parameter FILE_NAME = "table.mem"
)(
    input logic [9:0] x,
    input logic [9:0] y,

    output logic [3:0] pixel
);

    logic [3:0] memory [0:WIDTH*HEIGHT-1];

    initial begin
        $readmemh(FILE_NAME, memory);
    end

    always_comb begin

        pixel = 4'b0000;

        if (x < WIDTH && y < HEIGHT)
            pixel = memory[y * WIDTH + x];

    end

endmodule

