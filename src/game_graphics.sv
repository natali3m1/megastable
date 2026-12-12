
module game_graphics #(
    parameter int PADDLE_SIZE_NORMAL = 48,
    parameter int PADDLE_SIZE_SMALL = 32,
    parameter int PUCK_SIZE = 16,

    parameter int SCREEN_WIDTH = 640,
    parameter int SCREEN_HEIGHT = 480,

    parameter int GOAL_HEIGHT_NORMAL = 160,
    parameter int GOAL_HEIGHT_SMALL = 100
)(
    input logic clk,

    input logic [9:0] pixel_x,
    input logic [9:0] pixel_y,

    input logic [9:0] p1_x,
    input logic [9:0] p1_y,

    input logic [9:0] p2_x,
    input logic [9:0] p2_y,

    input logic signed [10:0] puck_x,
    input logic signed [10:0] puck_y,

    input logic [1:0] level,
    input logic [2:0] game_state,

    input logic show_start_overlay,

    output logic [2:0] rgb_game
);

    // ==========================================
    // 1. GAME STATES AND MENU DIMENSIONS
    // ==========================================

    localparam logic [2:0] START     = 3'b000;
    localparam logic [2:0] PLAY      = 3'b001;
    localparam logic [2:0] GAME_OVER = 3'b010;

    localparam int START_WIDTH  = 148;
    localparam int START_HEIGHT = 50;

    localparam int GAME_WIDTH  = 119;
    localparam int GAME_HEIGHT = 54;

    // Centered image positions
    localparam int START_LEFT =
        (SCREEN_WIDTH - START_WIDTH)/2;

    localparam int START_TOP = 178;

    localparam int GAME_LEFT =
        (SCREEN_WIDTH - GAME_WIDTH)/2;

    localparam int GAME_TOP = 248;

    // ==========================================
    // 2. TABLE COLORS AND DIMENSIONS
    // ==========================================

    localparam logic [2:0] BLACK = 3'b000;
    localparam logic [2:0] WHITE = 3'b111;
    localparam logic [2:0] CYAN  = 3'b011;
    localparam logic [2:0] RED   = 3'b100;
    localparam logic [2:0] BLUE  = 3'b001;

    localparam int BORDER_WIDTH = 4;

    localparam int CX = SCREEN_WIDTH/2;
    localparam int CY = SCREEN_HEIGHT/2;

    localparam int GT_NORMAL =
        (SCREEN_HEIGHT-GOAL_HEIGHT_NORMAL)/2;

    localparam int GB_NORMAL =
        (SCREEN_HEIGHT+GOAL_HEIGHT_NORMAL)/2;

    localparam int GT_SMALL =
        (SCREEN_HEIGHT-GOAL_HEIGHT_SMALL)/2;

    localparam int GB_SMALL =
        (SCREEN_HEIGHT+GOAL_HEIGHT_SMALL)/2;

    logic small_paddles;
    logic [5:0] paddle_size;
    logic signed [12:0] paddle_radius;

    assign small_paddles = (level == 2'd3);

    assign paddle_size = small_paddles ?
                         PADDLE_SIZE_SMALL :
                         PADDLE_SIZE_NORMAL;

    assign paddle_radius = small_paddles ?
                           PADDLE_SIZE_SMALL/2 :
                           PADDLE_SIZE_NORMAL/2;

    logic visible;

    assign visible =
        pixel_x < SCREEN_WIDTH &&
        pixel_y < SCREEN_HEIGHT;

    // ==========================================
    // 3. TABLE STAGE 1: COORDINATE DISTANCES
    // ==========================================

    logic [9:0] dx_t1, dy_t1;
    logic [9:0] x_t1, y_t1;

    logic small_goal_t1;

    always_ff @(posedge clk) begin

        dx_t1 <= pixel_x >= CX ?
                 pixel_x-CX : CX-pixel_x;

        dy_t1 <= pixel_y >= CY ?
                 pixel_y-CY : CY-pixel_y;

        x_t1 <= pixel_x;
        y_t1 <= pixel_y;

        small_goal_t1 <= level >= 2'd2;

    end

    // ==========================================
    // 4. TABLE STAGE 2: GEOMETRY
    // ==========================================

    logic [10:0] sum_t2;
    logic [9:0] dx_t2, dy_t2;

    logic outer_h_t2;
    logic outer_v_t2;
    logic inner_t2;
    logic dash_t2;

    logic goal_t2;
    logic left_t2;
    logic right_t2;

    logic left_line_t2;
    logic right_line_t2;

    logic face1_t2;
    logic face2_t2;

    logic goal_edge;

    assign goal_edge = small_goal_t1 ?
        (y_t1 < GT_SMALL+3 ||
         y_t1 >= GB_SMALL-3) :
        (y_t1 < GT_NORMAL+3 ||
         y_t1 >= GB_NORMAL-3);

    always_ff @(posedge clk) begin

        dx_t2 <= dx_t1;
        dy_t2 <= dy_t1;

        sum_t2 <= {1'b0,dx_t1} +
                  {1'b0,dy_t1};

        // Thick outer borders.
        outer_h_t2 <=
            y_t1 < BORDER_WIDTH ||
            y_t1 >= SCREEN_HEIGHT-BORDER_WIDTH;

        outer_v_t2 <=
            x_t1 < BORDER_WIDTH ||
            x_t1 >= SCREEN_WIDTH-BORDER_WIDTH;

        // Thin decorative inner borders.
        inner_t2 <=
            x_t1 == 12 ||
            x_t1 == SCREEN_WIDTH-13 ||
            y_t1 == 12 ||
            y_t1 == SCREEN_HEIGHT-13;

        // Dashed center line.
        dash_t2 <= dx_t1 <= 1 && y_t1[3];

        // Goal opening depends on level.
        goal_t2 <= small_goal_t1 ?
            (y_t1 >= GT_SMALL &&
             y_t1 < GB_SMALL) :
            (y_t1 >= GT_NORMAL &&
             y_t1 < GB_NORMAL);

        left_t2 <= x_t1 < 28;

        right_t2 <=
            x_t1 >= SCREEN_WIDTH-28;

        // Colored goal outlines.
        left_line_t2 <=
            x_t1 >= 24 || goal_edge;

        right_line_t2 <=
            x_t1 < SCREEN_WIDTH-24 ||
            goal_edge;

        // Player 1 faceoff marking.
        face1_t2 <=
            (
                x_t1 >= SCREEN_WIDTH/4-14 &&
                x_t1 <= SCREEN_WIDTH/4+14 &&
                dy_t1 <= 1
            ) ||
            (
                x_t1 >= SCREEN_WIDTH/4-1 &&
                x_t1 <= SCREEN_WIDTH/4+1 &&
                dy_t1 <= 14
            );

        // Player 2 faceoff marking.
        face2_t2 <=
            (
                x_t1 >= 3*SCREEN_WIDTH/4-14 &&
                x_t1 <= 3*SCREEN_WIDTH/4+14 &&
                dy_t1 <= 1
            ) ||
            (
                x_t1 >= 3*SCREEN_WIDTH/4-1 &&
                x_t1 <= 3*SCREEN_WIDTH/4+1 &&
                dy_t1 <= 14
            );

    end

    // ==========================================
    // 5. TABLE STAGE 3: BACKGROUND COLOR
    // ==========================================

    logic ring;
    logic center_dot;

    logic [2:0] table_rgb;

    assign ring =
        dx_t2 <= 68 &&
        dy_t2 <= 68 &&
        sum_t2 <= 96 &&
        !(
            dx_t2 <= 65 &&
            dy_t2 <= 65 &&
            sum_t2 <= 92
        );

    assign center_dot =
        dx_t2 <= 4 &&
        dy_t2 <= 4 &&
        sum_t2 <= 6;

    always_comb begin

        table_rgb = BLACK;

        if (inner_t2 || dash_t2)
            table_rgb = CYAN;

        if (face1_t2)
            table_rgb = RED;

        if (face2_t2)
            table_rgb = BLUE;

        if (outer_h_t2 || outer_v_t2)
            table_rgb = CYAN;

        if (goal_t2 && left_t2)
            table_rgb = left_line_t2 ?
                        RED : BLACK;

        if (goal_t2 && right_t2)
            table_rgb = right_line_t2 ?
                        BLUE : BLACK;

        if (goal_t2 && outer_v_t2)
            table_rgb = BLACK;

    end

    // ==========================================
    // 6. BACKGROUND AND STATE PIPELINE
    // ==========================================

    logic [5:0] visible_pipe = 6'b0;
    logic [5:0] playing_pipe = 6'b0;
    logic [5:0] waiting_pipe = 6'b0;
    logic [5:0] game_over_pipe = 6'b0;
    logic [5:0] start_overlay_pipe = 6'b0;

    logic [2:0] table_pipe [2:5];

    integer i;

    always_ff @(posedge clk) begin

        visible_pipe <= {
            visible_pipe[4:0],
            visible
        };

        playing_pipe <= {
            playing_pipe[4:0],
            (game_state == PLAY)
        };

        waiting_pipe <= {
            waiting_pipe[4:0],
            (game_state == START)
        };

        game_over_pipe <= {
            game_over_pipe[4:0],
            (game_state == GAME_OVER)
        };

        start_overlay_pipe <= {
            start_overlay_pipe[4:0],
            show_start_overlay
        };

        table_pipe[2] <= table_rgb;

        for (i = 3; i < 6; i = i+1)
            table_pipe[i] <= table_pipe[i-1];

    end

    // ==========================================
    // 7. SPRITE STAGE 1: TOP-LEFT COORDINATES
    // ==========================================

    logic signed [12:0] px_s1, py_s1;

    logic signed [12:0] p1_left_s1;
    logic signed [12:0] p1_top_s1;

    logic signed [12:0] p2_left_s1;
    logic signed [12:0] p2_top_s1;

    logic signed [12:0] puck_left_s1;
    logic signed [12:0] puck_top_s1;

    logic [5:0] size_s1;
    logic small_s1;

    always_ff @(posedge clk) begin

        px_s1 <= $signed({1'b0, pixel_x});
        py_s1 <= $signed({1'b0, pixel_y});

        p1_left_s1 <=
            $signed({1'b0,p1_x}) - paddle_radius;

        p1_top_s1 <=
            $signed({1'b0,p1_y}) - paddle_radius;

        p2_left_s1 <=
            $signed({1'b0,p2_x}) - paddle_radius;

        p2_top_s1 <=
            $signed({1'b0,p2_y}) - paddle_radius;

        puck_left_s1 <= puck_x - PUCK_SIZE/2;
        puck_top_s1  <= puck_y - PUCK_SIZE/2;

        size_s1 <= paddle_size;
        small_s1 <= small_paddles;

    end

    // ==========================================
    // 8. SPRITE STAGE 2: RELATIVE COORDINATES
    // ==========================================

    logic signed [12:0] p1_dx_s2, p1_dy_s2;
    logic signed [12:0] p2_dx_s2, p2_dy_s2;

    logic signed [12:0] puck_dx_s2;
    logic signed [12:0] puck_dy_s2;

    logic [5:0] size_s2;
    logic small_s2;

    always_ff @(posedge clk) begin

        p1_dx_s2 <= px_s1 - p1_left_s1;
        p1_dy_s2 <= py_s1 - p1_top_s1;

        p2_dx_s2 <= px_s1 - p2_left_s1;
        p2_dy_s2 <= py_s1 - p2_top_s1;

        puck_dx_s2 <= px_s1 - puck_left_s1;
        puck_dy_s2 <= py_s1 - puck_top_s1;

        size_s2 <= size_s1;
        small_s2 <= small_s1;

    end

    // ==========================================
    // 9. SPRITE STAGE 3: BOUNDARY CHECKS
    // ==========================================

    logic p1_inside_s3;
    logic p2_inside_s3;
    logic puck_inside_s3;

    logic [5:0] p1_x_s3, p1_y_s3;
    logic [5:0] p2_x_s3, p2_y_s3;

    logic [3:0] puck_x_s3, puck_y_s3;

    logic small_s3;

    always_ff @(posedge clk) begin

        p1_inside_s3 <=
            (p1_dx_s2 >= 0) &&
            (p1_dx_s2 < $signed({1'b0,size_s2})) &&
            (p1_dy_s2 >= 0) &&
            (p1_dy_s2 < $signed({1'b0,size_s2}));

        p2_inside_s3 <=
            (p2_dx_s2 >= 0) &&
            (p2_dx_s2 < $signed({1'b0,size_s2})) &&
            (p2_dy_s2 >= 0) &&
            (p2_dy_s2 < $signed({1'b0,size_s2}));

        puck_inside_s3 <=
            (puck_dx_s2 >= 0) &&
            (puck_dx_s2 < PUCK_SIZE) &&
            (puck_dy_s2 >= 0) &&
            (puck_dy_s2 < PUCK_SIZE);

        p1_x_s3 <= p1_dx_s2[5:0];
        p1_y_s3 <= p1_dy_s2[5:0];

        p2_x_s3 <= p2_dx_s2[5:0];
        p2_y_s3 <= p2_dy_s2[5:0];

        puck_x_s3 <= puck_dx_s2[3:0];
        puck_y_s3 <= puck_dy_s2[3:0];

        small_s3 <= small_s2;

    end

    // ==========================================
    // 10. SPRITE STAGE 4: PADDLE SCALING
    // ==========================================

    logic [5:0] p1_local_x, p1_local_y;
    logic [5:0] p2_local_x, p2_local_y;

    logic [3:0] puck_local_x, puck_local_y;

    logic p1_inside_s4;
    logic p2_inside_s4;
    logic puck_inside_s4;

    always_ff @(posedge clk) begin

        p1_inside_s4 <= p1_inside_s3;
        p2_inside_s4 <= p2_inside_s3;
        puck_inside_s4 <= puck_inside_s3;

        if (small_s3) begin

            p1_local_x <=
                p1_x_s3 + (p1_x_s3 >> 1);

            p1_local_y <=
                p1_y_s3 + (p1_y_s3 >> 1);

            p2_local_x <=
                p2_x_s3 + (p2_x_s3 >> 1);

            p2_local_y <=
                p2_y_s3 + (p2_y_s3 >> 1);

        end
        else begin

            p1_local_x <= p1_x_s3;
            p1_local_y <= p1_y_s3;

            p2_local_x <= p2_x_s3;
            p2_local_y <= p2_y_s3;

        end

        puck_local_x <= puck_x_s3;
        puck_local_y <= puck_y_s3;

    end

    // ==========================================
    // 11. SPRITE PIXEL SIGNALS
    // ==========================================

    logic [3:0] p1_pixel;
    logic [3:0] p2_pixel;
    logic [3:0] puck_pixel;

    logic [3:0] start_pixel;
    logic [3:0] game_pixel;

    // ==========================================
    // 12. START AND GAME IMAGE COORDINATE PIPELINE
    // ==========================================

    // Stage 2: calculate image-relative coordinates.
    logic signed [12:0] start_dx_s2;
    logic signed [12:0] start_dy_s2;

    logic signed [12:0] game_dx_s2;
    logic signed [12:0] game_dy_s2;

    always_ff @(posedge clk) begin

        start_dx_s2 <= px_s1 - START_LEFT;
        start_dy_s2 <= py_s1 - START_TOP;

        game_dx_s2 <= px_s1 - GAME_LEFT;
        game_dy_s2 <= py_s1 - GAME_TOP;

    end

    // Stage 3: check boundaries and prepare local coordinates.
    logic start_inside_s3;
    logic game_inside_s3;

    logic [7:0] start_x_s3;
    logic [5:0] start_y_s3;

    logic [6:0] game_x_s3;
    logic [5:0] game_y_s3;

    always_ff @(posedge clk) begin

        start_inside_s3 <=
            (start_dx_s2 >= 0) &&
            (start_dx_s2 < START_WIDTH) &&
            (start_dy_s2 >= 0) &&
            (start_dy_s2 < START_HEIGHT);

        game_inside_s3 <=
            (game_dx_s2 >= 0) &&
            (game_dx_s2 < GAME_WIDTH) &&
            (game_dy_s2 >= 0) &&
            (game_dy_s2 < GAME_HEIGHT);

        start_x_s3 <= start_dx_s2[7:0];
        start_y_s3 <= start_dy_s2[5:0];

        game_x_s3 <= game_dx_s2[6:0];
        game_y_s3 <= game_dy_s2[5:0];

    end

    // Stage 4: register local coordinates and boundary flags.
    logic [7:0] start_local_x;
    logic [5:0] start_local_y;

    logic [6:0] game_local_x;
    logic [5:0] game_local_y;

    logic start_inside_s4;
    logic game_inside_s4;

    always_ff @(posedge clk) begin

        start_local_x <= start_x_s3;
        start_local_y <= start_y_s3;

        game_local_x <= game_x_s3;
        game_local_y <= game_y_s3;

        start_inside_s4 <= start_inside_s3;
        game_inside_s4 <= game_inside_s3;

    end

    // ==========================================
    // 13. PLAYER 1 SPRITE ROM
    // ==========================================

    sprite_rom #(
        .WIDTH(48),
        .HEIGHT(48),
        .FILE_NAME("player1.mem")
    ) player1_rom (
        .clk(clk),
        .x(p1_local_x),
        .y(p1_local_y),
        .pixel(p1_pixel)
    );

    // ==========================================
    // 14. PLAYER 2 SPRITE ROM
    // ==========================================

    sprite_rom #(
        .WIDTH(48),
        .HEIGHT(48),
        .FILE_NAME("player2.mem")
    ) player2_rom (
        .clk(clk),
        .x(p2_local_x),
        .y(p2_local_y),
        .pixel(p2_pixel)
    );

    // ==========================================
    // 15. PUCK SPRITE ROM
    // ==========================================

    sprite_rom #(
        .WIDTH(16),
        .HEIGHT(16),
        .FILE_NAME("puck.mem")
    ) puck_rom (
        .clk(clk),
        .x(puck_local_x),
        .y(puck_local_y),
        .pixel(puck_pixel)
    );

    // ==========================================
    // 16. START IMAGE ROM
    // ==========================================

    sprite_rom #(
        .WIDTH(148),
        .HEIGHT(50),
        .FILE_NAME("start.mem")
    ) start_rom (
        .clk(clk),
        .x(start_local_x),
        .y(start_local_y),
        .pixel(start_pixel)
    );

    // ==========================================
    // 17. GAME IMAGE ROM
    // ==========================================

    sprite_rom #(
        .WIDTH(119),
        .HEIGHT(54),
        .FILE_NAME("game.mem")
    ) game_rom (
        .clk(clk),
        .x(game_local_x),
        .y(game_local_y),
        .pixel(game_pixel)
    );

    // ==========================================
    // 18. SPRITE PIPELINE ALIGNMENT
    // ==========================================

    logic [1:0] p1_inside_pipe = 2'b00;
    logic [1:0] p2_inside_pipe = 2'b00;
    logic [1:0] puck_inside_pipe = 2'b00;

    logic [1:0] start_inside_pipe = 2'b00;
    logic [1:0] game_inside_pipe = 2'b00;

    always_ff @(posedge clk) begin

        p1_inside_pipe <= {
            p1_inside_pipe[0],
            p1_inside_s4
        };

        p2_inside_pipe <= {
            p2_inside_pipe[0],
            p2_inside_s4
        };

        puck_inside_pipe <= {
            puck_inside_pipe[0],
            puck_inside_s4
        };

        start_inside_pipe <= {
            start_inside_pipe[0],
            start_inside_s4
        };

        game_inside_pipe <= {
            game_inside_pipe[0],
            game_inside_s4
        };

    end

    // ==========================================
    // 19. FINAL GAME GRAPHICS OUTPUT
    // ==========================================

        // ==========================================
    // 19. FINAL GAME GRAPHICS OUTPUT
    // ==========================================

    always_comb begin

        rgb_game = BLACK;

        if (visible_pipe[5]) begin

            // START waiting screen.
            if (waiting_pipe[5]) begin

                rgb_game = BLACK;

                // Draw START.
                if (start_inside_pipe[1] &&
                    start_pixel[3])

                    rgb_game = start_pixel[2:0];

                // Draw GAME underneath START.
                if (game_inside_pipe[1] &&
                    game_pixel[3])

                    rgb_game = game_pixel[2:0];

            end

            // GAME OVER screen.
            else if (game_over_pipe[5]) begin

                rgb_game = BLACK;

                if (game_inside_pipe[1] &&
                    game_pixel[3])

                    rgb_game = game_pixel[2:0];

            end

            // Normal gameplay.
            else begin

                rgb_game = table_pipe[5];

                if (playing_pipe[5]) begin

                    // Player 1.
                    if (p1_inside_pipe[1] &&
                        p1_pixel[3])

                        rgb_game = p1_pixel[2:0];

                    // Player 2.
                    if (p2_inside_pipe[1] &&
                        p2_pixel[3])

                        rgb_game = p2_pixel[2:0];

                    // Solid white puck.
                    if (puck_inside_pipe[1] &&
                        puck_pixel[3])

                        rgb_game = WHITE;

                    // START overlay during gameplay.
                    if (start_overlay_pipe[5] &&
                        start_inside_pipe[1] &&
                        start_pixel[3])

                        rgb_game = start_pixel[2:0];

                end

            end

        end

    end

endmodule




// ==============================================
// SPRITE ROM MODULE
// ==============================================

module sprite_rom #(
    parameter int WIDTH = 48,
    parameter int HEIGHT = 48,
    parameter FILE_NAME = "player1.mem"
)(
    input logic clk,

    input logic [$clog2(WIDTH)-1:0] x,
    input logic [$clog2(HEIGHT)-1:0] y,

    output logic [3:0] pixel
);

    localparam int DEPTH = WIDTH * HEIGHT;
    localparam int ADDR_WIDTH = $clog2(DEPTH);

    logic [3:0] memory [0:DEPTH-1];

    logic [ADDR_WIDTH-1:0] address;
    logic [ADDR_WIDTH-1:0] x_ext, y_ext;

    logic valid_address;

    assign x_ext = x;
    assign y_ext = y;

    initial begin
        $readmemh(FILE_NAME, memory);
    end

    // ROM STAGE 1: calculate memory address.
    always_ff @(posedge clk) begin

        valid_address <=
            (x < WIDTH && y < HEIGHT);

        if (WIDTH == 48)

            address <=
                (y_ext << 5) +
                (y_ext << 4) +
                x_ext;

        else if (WIDTH == 16)

            address <=
                (y_ext << 4) +
                x_ext;

        else

            address <=
                y_ext * WIDTH + x_ext;

    end

    // ROM STAGE 2: read pixel from memory.
    always_ff @(posedge clk) begin

        if (valid_address)
            pixel <= memory[address];

        else
            pixel <= 4'b0000;

    end

endmodule
