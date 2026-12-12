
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

    input logic [3:0] p1_score,
    input logic [3:0] p2_score,

    output logic [2:0] rgb_game
);

    // ==========================================
    // 1. GAME STATES AND COLORS
    // ==========================================

    localparam logic [2:0] START     = 3'b000;
    localparam logic [2:0] PLAY      = 3'b001;
    localparam logic [2:0] GAME_OVER = 3'b010;

    localparam logic [2:0] BLACK = 3'b000;
    localparam logic [2:0] WHITE = 3'b111;
    localparam logic [2:0] CYAN  = 3'b011;
    localparam logic [2:0] RED   = 3'b100;
    localparam logic [2:0] BLUE  = 3'b001;

    // ==========================================
    // 2. TABLE DIMENSIONS
    // ==========================================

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
    // 3. TABLE STAGE 1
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
    // 4. TABLE STAGE 2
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

        outer_h_t2 <=
            y_t1 < BORDER_WIDTH ||
            y_t1 >= SCREEN_HEIGHT-BORDER_WIDTH;

        outer_v_t2 <=
            x_t1 < BORDER_WIDTH ||
            x_t1 >= SCREEN_WIDTH-BORDER_WIDTH;

        inner_t2 <=
            x_t1 == 12 ||
            x_t1 == SCREEN_WIDTH-13 ||
            y_t1 == 12 ||
            y_t1 == SCREEN_HEIGHT-13;

        dash_t2 <= dx_t1 <= 1 && y_t1[3];

        goal_t2 <= small_goal_t1 ?
            (y_t1 >= GT_SMALL &&
             y_t1 < GB_SMALL) :
            (y_t1 >= GT_NORMAL &&
             y_t1 < GB_NORMAL);

        left_t2 <= x_t1 < 28;

        right_t2 <= x_t1 >= SCREEN_WIDTH-28;

        left_line_t2 <=
            x_t1 >= 24 || goal_edge;

        right_line_t2 <=
            x_t1 < SCREEN_WIDTH-24 || goal_edge;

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
    // 5. TABLE STAGE 3
    // ==========================================

    logic [2:0] table_rgb;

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
            table_rgb = left_line_t2 ? RED : BLACK;

        if (goal_t2 && right_t2)
            table_rgb = right_line_t2 ? BLUE : BLACK;

        if (goal_t2 && outer_v_t2)
            table_rgb = BLACK;

    end

    // ==========================================
    // 6. TABLE PIPELINE
    // ==========================================

    logic [5:0] visible_pipe = 6'b0;
    logic [5:0] playing_pipe = 6'b0;

    logic [2:0] table_pipe [2:5];

    integer i;

    always_ff @(posedge clk) begin

        visible_pipe <= {
            visible_pipe[4:0], visible
        };

        playing_pipe <= {
            playing_pipe[4:0], (game_state == PLAY)
        };

        table_pipe[2] <= table_rgb;

        for (i = 3; i < 6; i = i+1)
            table_pipe[i] <= table_pipe[i-1];

    end

    // ==========================================
    // 7. SPRITE STAGE 1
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

        px_s1 <= $signed({1'b0,pixel_x});
        py_s1 <= $signed({1'b0,pixel_y});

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
    // 8. SPRITE STAGE 2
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
    // 9. SPRITE STAGE 3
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
    // 10. SPRITE STAGE 4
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

            p1_local_x <= p1_x_s3 + (p1_x_s3 >> 1);
            p1_local_y <= p1_y_s3 + (p1_y_s3 >> 1);

            p2_local_x <= p2_x_s3 + (p2_x_s3 >> 1);
            p2_local_y <= p2_y_s3 + (p2_y_s3 >> 1);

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
    // 11. GAMEPLAY SPRITE ROMS
    // ==========================================

    logic [3:0] p1_pixel;
    logic [3:0] p2_pixel;
    logic [3:0] puck_pixel;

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
    // 12. RETRO FONT ROM
    // ==========================================

    function automatic logic [14:0] glyph_bitmap(
        input logic [7:0] character
    );
        begin
            case (character)

                "A": glyph_bitmap = 15'b111_101_111_101_101;
                "E": glyph_bitmap = 15'b111_100_110_100_111;
                "G": glyph_bitmap = 15'b111_100_101_101_111;
                "M": glyph_bitmap = 15'b101_111_111_101_101;
                "O": glyph_bitmap = 15'b111_101_101_101_111;
                "P": glyph_bitmap = 15'b110_101_110_100_100;
                "R": glyph_bitmap = 15'b110_101_110_101_101;
                "S": glyph_bitmap = 15'b111_100_111_001_110;
                "T": glyph_bitmap = 15'b111_010_010_010_010;
                "V": glyph_bitmap = 15'b101_101_101_101_010;
                "!": glyph_bitmap = 15'b010_010_010_000_010;

                default:
                    glyph_bitmap = 15'b0;

            endcase
        end
    endfunction

    // ==========================================
    // 13. PIPELINED TEXT RENDERING
    // ==========================================

    // ------------------------------------------
    // STAGE 1: SELECT MESSAGE
    // ------------------------------------------

    logic [2:0] message_s1;
    logic [9:0] text_x_s1;
    logic [9:0] text_y_s1;

    always_ff @(posedge clk) begin

        message_s1 <= 3'd0;

        text_x_s1 <= pixel_x;
        text_y_s1 <= pixel_y;

        // PRESS START.

        if (game_state == START &&
            pixel_x >= 188 && pixel_x < 452 &&
            pixel_y >= 220 && pixel_y < 260)

            message_s1 <= 3'd1;

        // START! overlay.

        else if (game_state == PLAY &&
                 show_start_overlay &&
                 pixel_x >= 248 && pixel_x < 392 &&
                 pixel_y >= 220 && pixel_y < 260)

            message_s1 <= 3'd2;

        // GAME title.

        else if (game_state == PLAY &&
                 pixel_x >= 272 && pixel_x < 368 &&
                 pixel_y >= 24 && pixel_y < 64)

            message_s1 <= 3'd3;

        // GAME OVER.

        else if (game_state == GAME_OVER &&
                 pixel_x >= 212 && pixel_x < 428 &&
                 pixel_y >= 220 && pixel_y < 260)

            message_s1 <= 3'd4;

    end

    // ------------------------------------------
    // STAGE 2: SELECT CHARACTER
    // ------------------------------------------

    logic [7:0] character_next;
    logic [9:0] char_start_next;
    logic [9:0] text_top_next;

    always_comb begin

        character_next = " ";
        char_start_next = 10'd0;
        text_top_next = 10'd220;

        case (message_s1)

            // PRESS START

            3'd1: begin

                if (text_x_s1 < 212) begin
                    character_next = "P";
                    char_start_next = 188;
                end
                else if (text_x_s1 < 236) begin
                    character_next = "R";
                    char_start_next = 212;
                end
                else if (text_x_s1 < 260) begin
                    character_next = "E";
                    char_start_next = 236;
                end
                else if (text_x_s1 < 284) begin
                    character_next = "S";
                    char_start_next = 260;
                end
                else if (text_x_s1 < 308) begin
                    character_next = "S";
                    char_start_next = 284;
                end
                else if (text_x_s1 < 332) begin
                    character_next = " ";
                    char_start_next = 308;
                end
                else if (text_x_s1 < 356) begin
                    character_next = "S";
                    char_start_next = 332;
                end
                else if (text_x_s1 < 380) begin
                    character_next = "T";
                    char_start_next = 356;
                end
                else if (text_x_s1 < 404) begin
                    character_next = "A";
                    char_start_next = 380;
                end
                else if (text_x_s1 < 428) begin
                    character_next = "R";
                    char_start_next = 404;
                end
                else begin
                    character_next = "T";
                    char_start_next = 428;
                end

            end

            // START!

            3'd2: begin

                if (text_x_s1 < 272) begin
                    character_next = "S";
                    char_start_next = 248;
                end
                else if (text_x_s1 < 296) begin
                    character_next = "T";
                    char_start_next = 272;
                end
                else if (text_x_s1 < 320) begin
                    character_next = "A";
                    char_start_next = 296;
                end
                else if (text_x_s1 < 344) begin
                    character_next = "R";
                    char_start_next = 320;
                end
                else if (text_x_s1 < 368) begin
                    character_next = "T";
                    char_start_next = 344;
                end
                else begin
                    character_next = "!";
                    char_start_next = 368;
                end

            end

            // GAME

            3'd3: begin

                text_top_next = 24;

                if (text_x_s1 < 296) begin
                    character_next = "G";
                    char_start_next = 272;
                end
                else if (text_x_s1 < 320) begin
                    character_next = "A";
                    char_start_next = 296;
                end
                else if (text_x_s1 < 344) begin
                    character_next = "M";
                    char_start_next = 320;
                end
                else begin
                    character_next = "E";
                    char_start_next = 344;
                end

            end

            // GAME OVER

            3'd4: begin

                if (text_x_s1 < 236) begin
                    character_next = "G";
                    char_start_next = 212;
                end
                else if (text_x_s1 < 260) begin
                    character_next = "A";
                    char_start_next = 236;
                end
                else if (text_x_s1 < 284) begin
                    character_next = "M";
                    char_start_next = 260;
                end
                else if (text_x_s1 < 308) begin
                    character_next = "E";
                    char_start_next = 284;
                end
                else if (text_x_s1 < 332) begin
                    character_next = " ";
                    char_start_next = 308;
                end
                else if (text_x_s1 < 356) begin
                    character_next = "O";
                    char_start_next = 332;
                end
                else if (text_x_s1 < 380) begin
                    character_next = "V";
                    char_start_next = 356;
                end
                else if (text_x_s1 < 404) begin
                    character_next = "E";
                    char_start_next = 380;
                end
                else begin
                    character_next = "R";
                    char_start_next = 404;
                end

            end

            default: begin
                character_next = " ";
                char_start_next = 0;
                text_top_next = 0;
            end

        endcase

    end

    logic [7:0] character_s2;

    logic [9:0] text_x_s2;
    logic [9:0] text_y_s2;

    logic [9:0] char_start_s2;
    logic [9:0] text_top_s2;

    logic text_enabled_s2;

    always_ff @(posedge clk) begin

        character_s2 <= character_next;

        text_x_s2 <= text_x_s1;
        text_y_s2 <= text_y_s1;

        char_start_s2 <= char_start_next;
        text_top_s2 <= text_top_next;

        text_enabled_s2 <= (message_s1 != 0);

    end

    // ------------------------------------------
    // STAGE 3: RELATIVE COORDINATES AND FONT
    // ------------------------------------------

    logic [4:0] text_dx_s3;
    logic [5:0] text_dy_s3;

    logic [14:0] bitmap_s3;
    logic text_enabled_s3;

    always_ff @(posedge clk) begin

        text_dx_s3 <= text_x_s2 - char_start_s2;
        text_dy_s3 <= text_y_s2 - text_top_s2;

        bitmap_s3 <= glyph_bitmap(character_s2);

        text_enabled_s3 <= text_enabled_s2;

    end

    // ------------------------------------------
    // STAGE 4: SELECT FONT ROW
    // ------------------------------------------

    logic [2:0] row_bits_s4;
    logic [1:0] column_s4;

    logic text_enabled_s4;

    always_ff @(posedge clk) begin

        column_s4 <= text_dx_s3[4:3];

        text_enabled_s4 <= text_enabled_s3;

        case (text_dy_s3[5:3])

            3'd0: row_bits_s4 <= bitmap_s3[14:12];
            3'd1: row_bits_s4 <= bitmap_s3[11:9];
            3'd2: row_bits_s4 <= bitmap_s3[8:6];
            3'd3: row_bits_s4 <= bitmap_s3[5:3];
            3'd4: row_bits_s4 <= bitmap_s3[2:0];

            default: row_bits_s4 <= 3'b000;

        endcase

    end

    // ------------------------------------------
    // STAGE 5: SELECT FONT PIXEL
    // ------------------------------------------

    logic text_pixel_s5;

    always_ff @(posedge clk) begin

        if (text_enabled_s4) begin

            case (column_s4)

                2'd0: text_pixel_s5 <= row_bits_s4[2];
                2'd1: text_pixel_s5 <= row_bits_s4[1];
                2'd2: text_pixel_s5 <= row_bits_s4[0];

                default: text_pixel_s5 <= 1'b0;

            endcase

        end
        else begin

            text_pixel_s5 <= 1'b0;

        end

    end

    // ==========================================
    // 14. FINAL TEXT PIPELINE STAGE
    // ==========================================

    logic [5:0] text_pipe = 6'b0;

    always_ff @(posedge clk) begin

        text_pipe <= {text_pixel_s5, 5'b00000};

    end

    // ==========================================
    // 15. SPRITE PIPELINE ALIGNMENT
    // ==========================================

    logic [1:0] p1_inside_pipe = 2'b00;
    logic [1:0] p2_inside_pipe = 2'b00;
    logic [1:0] puck_inside_pipe = 2'b00;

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

    end

    // ==========================================
    // 16. FINAL GRAPHICS OUTPUT
    // ==========================================

    always_comb begin

        rgb_game = BLACK;

        if (visible_pipe[5]) begin

            // Table in every game state.
            rgb_game = table_pipe[5];

            // Paddles.
            if (p1_inside_pipe[1] && p1_pixel[3])
                rgb_game = p1_pixel[2:0];

            if (p2_inside_pipe[1] && p2_pixel[3])
                rgb_game = p2_pixel[2:0];

            // Puck.
            if (puck_inside_pipe[1] && puck_pixel[3])
                rgb_game = WHITE;

            // Text is drawn over the table and sprites.
            if (text_pipe[5])
                rgb_game = WHITE;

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

    localparam int DEPTH = WIDTH*HEIGHT;
    localparam int ADDR_WIDTH = $clog2(DEPTH);

    logic [3:0] memory [0:DEPTH-1];

    logic [ADDR_WIDTH-1:0] address;
    logic [ADDR_WIDTH-1:0] x_ext, y_ext;

    logic valid_address;

    assign x_ext = x;
    assign y_ext = y;

    initial begin
        $readmemh(FILE_NAME,memory);
    end

    always_ff @(posedge clk) begin

        valid_address <= (x < WIDTH && y < HEIGHT);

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
            address <= y_ext*WIDTH+x_ext;

    end

    always_ff @(posedge clk) begin

        if (valid_address)
            pixel <= memory[address];
        else
            pixel <= 4'b0000;

    end

endmodule
