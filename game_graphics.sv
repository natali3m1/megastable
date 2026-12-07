
module game_graphics #(
    parameter int SCREEN_WIDTH = 640,
    parameter int SCREEN_HEIGHT = 480,

    parameter int PADDLE_SIZE_NORMAL = 48,
    parameter int PADDLE_SIZE_SMALL = 32,
    parameter int PUCK_SIZE = 16,

    // Assumed game_state encoding:
    // 000 = WAIT
    // 001 = PLAY
    // 010 = GOAL
    // 011 = GAME_OVER
    parameter logic [2:0] PLAY_STATE = 3'b001
)(
    // VGA pixel coordinates
    input logic [9:0] pixel_x,
    input logic [9:0] pixel_y,

    // Paddle positions
    input logic [9:0] p1_x,
    input logic [9:0] p1_y,

    input logic [9:0] p2_x,
    input logic [9:0] p2_y,

    // Puck position
    input logic [9:0] puck_x,
    input logic [9:0] puck_y,

    // Game information
    input logic [1:0] level,
    input logic [2:0] game_state,

    // Final game graphics color
    output logic [2:0] rgb_game
);

    // ==========================================
    // 1. IMAGE PIXEL SIGNALS
    // ==========================================

    logic [3:0] table_pixel;
    logic [3:0] p1_pixel;
    logic [3:0] p2_pixel;
    logic [3:0] puck_pixel;

    // ==========================================
    // 2. LEVEL-DEPENDENT IMAGE SIZES
    // ==========================================

    integer paddle_size;

    always_comb begin
        if (level == 2'b11)
            paddle_size = PADDLE_SIZE_SMALL;
        else
            paddle_size = PADDLE_SIZE_NORMAL;
    end

    // ==========================================
    // 3. LOCAL SPRITE COORDINATES
    // ==========================================

    logic [9:0] p1_local_x, p1_local_y;
    logic [9:0] p2_local_x, p2_local_y;
    logic [9:0] puck_local_x, puck_local_y;

    integer signed px, py;

    integer signed p1_left, p1_top;
    integer signed p2_left, p2_top;
    integer signed puck_left, puck_top;

    logic p1_inside;
    logic p2_inside;
    logic puck_inside;

    // ==========================================
    // 4. OBJECT POSITION CALCULATIONS
    // ==========================================

    always_comb begin

        px = pixel_x;
        py = pixel_y;

        // Calculate image boundaries
        p1_left = $signed({1'b0, p1_x}) - paddle_size/2;
        p1_top  = $signed({1'b0, p1_y}) - paddle_size/2;

        p2_left = $signed({1'b0, p2_x}) - paddle_size/2;
        p2_top  = $signed({1'b0, p2_y}) - paddle_size/2;

        puck_left = $signed({1'b0, puck_x}) - PUCK_SIZE/2;
        puck_top  = $signed({1'b0, puck_y}) - PUCK_SIZE/2;

        // Check if current pixel is inside each sprite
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

        // Map the paddle image onto the selected display size.
        // The source paddle images are both 48 x 48.
        if (p1_inside) begin
            p1_local_x = ((px - p1_left) * 48) / paddle_size;
            p1_local_y = ((py - p1_top) * 48) / paddle_size;
        end

        if (p2_inside) begin
            p2_local_x = ((px - p2_left) * 48) / paddle_size;
            p2_local_y = ((py - p2_top) * 48) / paddle_size;
        end

        if (puck_inside) begin
            puck_local_x = px - puck_left;
            puck_local_y = py - puck_top;
        end

    end

    // ==========================================
    // 5. LOAD IMAGE MEMORY
    // ==========================================

    // Table: 640 x 480
    sprite_rom #(
        .WIDTH(640),
        .HEIGHT(480),
        .FILE_NAME("table.mem")
    ) table_rom (
        .x(pixel_x),
        .y(pixel_y),
        .pixel(table_pixel)
    );

    // Player 1: 48 x 48
    sprite_rom #(
        .WIDTH(48),
        .HEIGHT(48),
        .FILE_NAME("player1.mem")
    ) player1_rom (
        .x(p1_local_x),
        .y(p1_local_y),
        .pixel(p1_pixel)
    );

    // Player 2: 48 x 48
    sprite_rom #(
        .WIDTH(48),
        .HEIGHT(48),
        .FILE_NAME("player2.mem")
    ) player2_rom (
        .x(p2_local_x),
        .y(p2_local_y),
        .pixel(p2_pixel)
    );

    // Puck: 16 x 16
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
    // 6. COMBINE GRAPHICS
    // ==========================================

    always_comb begin

        // Draw table first
        rgb_game = table_pixel[2:0];

        // Draw moving objects during gameplay
        if (game_state == PLAY_STATE) begin

            // Player 1
            if (p1_inside && p1_pixel[3])
                rgb_game = p1_pixel[2:0];

            // Player 2
            if (p2_inside && p2_pixel[3])
                rgb_game = p2_pixel[2:0];

            // Puck (top layer)
            if (puck_inside && puck_pixel[3])
                rgb_game = puck_pixel[2:0];

        end

    end

endmodule
