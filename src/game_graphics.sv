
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
    // 1. GAME STATES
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
    // 6. GAME STATE AND TABLE PIPELINE
    // ==========================================

    logic [5:0] visible_pipe = 6'b0;
    logic [5:0] playing_pipe = 6'b0;
    logic [5:0] waiting_pipe = 6'b0;
    logic [5:0] game_over_pipe = 6'b0;

    logic [2:0] table_pipe [2:5];

    integer i;

    always_ff @(posedge clk) begin

        visible_pipe <= {
            visible_pipe[4:0], visible
        };

        playing_pipe <= {
            playing_pipe[4:0], (game_state == PLAY)
        };

        waiting_pipe <= {
            waiting_pipe[4:0], (game_state == START)
        };

        game_over_pipe <= {
            game_over_pipe[4:0], (game_state == GAME_OVER)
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
    // 12. RETRO FONT
    // ==========================================

    function automatic [14:0] font3x5(input logic [7:0] c);
        begin
            case (c)
                "A": font3x5 = 15'b111_101_111_101_101;
                "B": font3x5 = 15'b110_101_110_101_110;
                "C": font3x5 = 15'b111_100_100_100_111;
                "D": font3x5 = 15'b110_101_101_101_110;
                "E": font3x5 = 15'b111_100_110_100_111;
                "F": font3x5 = 15'b111_100_110_100_100;
                "G": font3x5 = 15'b111_100_101_101_111;
                "H": font3x5 = 15'b101_101_111_101_101;
                "I": font3x5 = 15'b111_010_010_010_111;
                "J": font3x5 = 15'b001_001_001_101_111;
                "K": font3x5 = 15'b101_101_110_101_101;
                "L": font3x5 = 15'b100_100_100_100_111;
                "M": font3x5 = 15'b101_111_111_101_101;
                "N": font3x5 = 15'b101_111_111_111_101;
                "O": font3x5 = 15'b111_101_101_101_111;
                "P": font3x5 = 15'b110_101_110_100_100;
                "Q": font3x5 = 15'b111_101_101_111_001;
                "R": font3x5 = 15'b110_101_110_101_101;
                "S": font3x5 = 15'b111_100_111_001_110;
                "T": font3x5 = 15'b111_010_010_010_010;
                "U": font3x5 = 15'b101_101_101_101_111;
                "V": font3x5 = 15'b101_101_101_101_010;
                "W": font3x5 = 15'b101_101_111_111_101;
                "X": font3x5 = 15'b101_101_010_101_101;
                "Y": font3x5 = 15'b101_101_010_010_010;
                "Z": font3x5 = 15'b111_001_010_100_111;

                "0": font3x5 = 15'b111_101_101_101_111;
                "1": font3x5 = 15'b010_110_010_010_111;
                "2": font3x5 = 15'b110_001_111_100_111;
                "3": font3x5 = 15'b110_001_111_001_110;
                "4": font3x5 = 15'b101_101_111_001_001;
                "5": font3x5 = 15'b111_100_110_001_110;
                "6": font3x5 = 15'b011_100_111_101_111;
                "7": font3x5 = 15'b111_001_010_010_010;
                "8": font3x5 = 15'b111_101_111_101_111;
                "9": font3x5 = 15'b111_101_111_001_110;

                "!": font3x5 = 15'b010_010_010_000_010;

                default: font3x5 = 15'b0;
            endcase
        end
    endfunction

    // ==========================================
    // 13. TEXT CHARACTER SELECTION
    // ==========================================

    // Modes:
    // 0 = AIR HOCKEY
    // 1 = PRESS START
    // 2 = START!
    // 3 = GAME OVER
    // 4 = PLAYER 1
    // 5 = PLAYER 2
    // 6 = PLAYER 1 SCORE
    // 7 = PLAYER 2 SCORE

    function automatic [7:0] text_character(
        input integer mode,
        input integer index,
        input logic [3:0] score1,
        input logic [3:0] score2
    );
        begin

            text_character = " ";

            case (mode)

                0: case(index)
                    0:text_character="A";
                    1:text_character="I";
                    2:text_character="R";
                    4:text_character="H";
                    5:text_character="O";
                    6:text_character="C";
                    7:text_character="K";
                    8:text_character="E";
                    9:text_character="Y";
                    default:text_character=" ";
                endcase

                1: case(index)
                    0:text_character="P";
                    1:text_character="R";
                    2:text_character="E";
                    3:text_character="S";
                    4:text_character="S";
                    6:text_character="S";
                    7:text_character="T";
                    8:text_character="A";
                    9:text_character="R";
                    10:text_character="T";
                    default:text_character=" ";
                endcase

                2: case(index)
                    0:text_character="S";
                    1:text_character="T";
                    2:text_character="A";
                    3:text_character="R";
                    4:text_character="T";
                    5:text_character="!";
                    default:text_character=" ";
                endcase

                3: case(index)
                    0:text_character="G";
                    1:text_character="A";
                    2:text_character="M";
                    3:text_character="E";
                    5:text_character="O";
                    6:text_character="V";
                    7:text_character="E";
                    8:text_character="R";
                    default:text_character=" ";
                endcase

                4: case(index)
                    0:text_character="P";
                    1:text_character="L";
                    2:text_character="A";
                    3:text_character="Y";
                    4:text_character="E";
                    5:text_character="R";
                    7:text_character="1";
                    default:text_character=" ";
                endcase

                5: case(index)
                    0:text_character="P";
                    1:text_character="L";
                    2:text_character="A";
                    3:text_character="Y";
                    4:text_character="E";
                    5:text_character="R";
                    7:text_character="2";
                    default:text_character=" ";
                endcase

                6: text_character = 8'h30 + {4'b0000,score1};
                7: text_character = 8'h30 + {4'b0000,score2};

                default: text_character = " ";

            endcase
        end
    endfunction

    // ==========================================
    // 14. TEXT PIXEL GENERATOR
    // ==========================================

    function automatic logic draw_text(
        input integer px,
        input integer py,
        input integer left_edge,
        input integer top_edge,
        input integer scale,
        input integer mode,
        input integer character_count,
        input logic [3:0] score1,
        input logic [3:0] score2
    );

        integer relative_x;
        integer relative_y;
        integer char_index;
        integer char_x;
        integer char_y;
        integer bit_index;

        reg [14:0] character_bitmap;
        reg [7:0] character_code;

        begin

            draw_text = 1'b0;

            relative_x = px-left_edge;
            relative_y = py-top_edge;

            if (relative_x >= 0 &&
                relative_y >= 0 &&
                relative_y < 5*scale &&
                relative_x < character_count*4*scale) begin

                char_index = relative_x/(4*scale);
                char_x = (relative_x%(4*scale))/scale;
                char_y = relative_y/scale;

                if (char_x < 3 && char_index < character_count) begin

                    character_code =
                        text_character(mode,char_index,score1,score2);

                    character_bitmap = font3x5(character_code);

                    bit_index = 14-char_y*3-char_x;

                    draw_text = character_bitmap[bit_index];

                end
            end
        end
    endfunction

    // ==========================================
    // 15. TEXT RENDERING
    // ==========================================

    logic text_active_now;
    logic [2:0] text_color_now;

    always_comb begin

        text_active_now = 1'b0;
        text_color_now = BLACK;

        // --------------------------------------
        // WAITING SCREEN
        // --------------------------------------

        if (game_state == START) begin

            // AIR HOCKEY title.
            if (draw_text(
                pixel_x,pixel_y,
                160,100,8,0,10,
                p1_score,p2_score
            )) begin
                text_active_now = 1'b1;
                text_color_now = CYAN;
            end

            // PRESS START.
            if (draw_text(
                pixel_x,pixel_y,
                144,265,8,1,11,
                p1_score,p2_score
            )) begin
                text_active_now = 1'b1;
                text_color_now = WHITE;
            end

            // Button border.
            if (pixel_x >= 125 && pixel_x <= 515 &&
                pixel_y >= 245 && pixel_y <= 325 &&
                (pixel_x < 129 || pixel_x > 511 ||
                 pixel_y < 249 || pixel_y > 321)) begin

                text_active_now = 1'b1;
                text_color_now = CYAN;

            end

        end

        // --------------------------------------
        // START! OVERLAY
        // --------------------------------------

        else if (game_state == PLAY && show_start_overlay) begin

            if (draw_text(
                pixel_x,pixel_y,
                128,200,16,2,6,
                p1_score,p2_score
            )) begin

                text_active_now = 1'b1;
                text_color_now = WHITE;

            end

        end

        // --------------------------------------
        // GAME OVER SCREEN
        // --------------------------------------

        else if (game_state == GAME_OVER) begin

            // GAME OVER title.
            if (draw_text(
                pixel_x,pixel_y,
                104,45,16,3,9,
                p1_score,p2_score
            )) begin

                text_active_now = 1'b1;
                text_color_now = RED;

            end

            // Player 1 label.
            if (draw_text(
                pixel_x,pixel_y,
                75,190,5,4,8,
                p1_score,p2_score
            )) begin

                text_active_now = 1'b1;
                text_color_now = CYAN;

            end

            // Player 2 label.
            if (draw_text(
                pixel_x,pixel_y,
                435,190,5,5,8,
                p1_score,p2_score
            )) begin

                text_active_now = 1'b1;
                text_color_now = RED;

            end

            // Player 1 score.
            if (draw_text(
                pixel_x,pixel_y,
                215,270,20,6,1,
                p1_score,p2_score
            )) begin

                text_active_now = 1'b1;
                text_color_now = WHITE;

            end

            // Player 2 score.
            if (draw_text(
                pixel_x,pixel_y,
                375,270,20,7,1,
                p1_score,p2_score
            )) begin

                text_active_now = 1'b1;
                text_color_now = WHITE;

            end

        end

    end

    // ==========================================
    // 16. TEXT PIPELINE
    // ==========================================

    logic [5:0] text_active_pipe = 6'b0;
    logic [2:0] text_color_pipe [0:5];

    integer text_i;

    always_ff @(posedge clk) begin

        text_active_pipe <= {
            text_active_pipe[4:0],
            text_active_now
        };

        text_color_pipe[0] <= text_color_now;

        for (text_i=1; text_i<6; text_i=text_i+1)
            text_color_pipe[text_i] <= text_color_pipe[text_i-1];

    end

    // ==========================================
    // 17. SPRITE PIPELINE ALIGNMENT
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
    // 18. FINAL GRAPHICS OUTPUT
    // ==========================================

    always_comb begin

        rgb_game = BLACK;

        if (visible_pipe[5]) begin

            // Waiting and game-over screens use black backgrounds.
            if (waiting_pipe[5] || game_over_pipe[5]) begin

                rgb_game = BLACK;

            end
            else begin

                rgb_game = table_pipe[5];

                if (playing_pipe[5]) begin

                    if (p1_inside_pipe[1] && p1_pixel[3])
                        rgb_game = p1_pixel[2:0];

                    if (p2_inside_pipe[1] && p2_pixel[3])
                        rgb_game = p2_pixel[2:0];

                    if (puck_inside_pipe[1] && puck_pixel[3])
                        rgb_game = WHITE;

                end

            end

            // Text appears on top of the background and sprites.
            if (text_active_pipe[5])
                rgb_game = text_color_pipe[5];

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
