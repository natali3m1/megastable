
module score_display (

    input logic [9:0] pixel_x,
    input logic [9:0] pixel_y,

    input logic [3:0] p1_score,
    input logic [3:0] p2_score,

    input logic [1:0] level,

    output logic [2:0] rgb_score,
    output logic score_mask

);

    // ==========================================
    // 1. DIGIT VALUES
    // ==========================================

    logic [3:0] p1_tens, p1_ones;
    logic [3:0] p2_tens, p2_ones;
    logic [3:0] level_digit;

    always_comb begin

        p1_tens = p1_score / 10;
        p1_ones = p1_score % 10;

        p2_tens = p2_score / 10;
        p2_ones = p2_score % 10;

        case (level)
            2'b01: level_digit = 1;
            2'b10: level_digit = 2;
            2'b11: level_digit = 3;
            default: level_digit = 1;
        endcase

    end

    // ==========================================
    // 2. SEVEN-SEGMENT DIGIT GENERATOR
    // ==========================================

    function automatic logic [6:0] digit_segments(
        input logic [3:0] digit
    );

        begin
            case (digit)

                0: digit_segments = 7'b1111110;
                1: digit_segments = 7'b0110000;
                2: digit_segments = 7'b1101101;
                3: digit_segments = 7'b1111001;
                4: digit_segments = 7'b0110011;
                5: digit_segments = 7'b1011011;
                6: digit_segments = 7'b1011111;
                7: digit_segments = 7'b1110000;
                8: digit_segments = 7'b1111111;
                9: digit_segments = 7'b1111011;

                // Letter L
                10: digit_segments = 7'b0001110;

                default: digit_segments = 7'b0000000;

            endcase
        end

    endfunction

    // ==========================================
    // 3. DETERMINE WHETHER A DIGIT PIXEL IS ON
    // ==========================================

    function automatic logic digit_pixel(
        input logic [3:0] digit,
        input integer x,
        input integer y
    );

        logic [6:0] seg;

        begin

            seg = digit_segments(digit);

            digit_pixel = 0;

            // Top segment
            if (seg[6] && x >= 5 && x < 15 && y < 3)
                digit_pixel = 1;

            // Upper right
            if (seg[5] && x >= 15 && y >= 3 && y < 15)
                digit_pixel = 1;

            // Lower right
            if (seg[4] && x >= 15 && y >= 16 && y < 28)
                digit_pixel = 1;

            // Bottom
            if (seg[3] && x >= 5 && x < 15 && y >= 28)
                digit_pixel = 1;

            // Lower left
            if (seg[2] && x < 5 && y >= 16 && y < 28)
                digit_pixel = 1;

            // Upper left
            if (seg[1] && x < 5 && y >= 3 && y < 15)
                digit_pixel = 1;

            // Middle
            if (seg[0] && x >= 5 && x < 15 &&
                y >= 13 && y < 17)
                digit_pixel = 1;

        end

    endfunction

    // ==========================================
    // 4. SCORE PIXEL GENERATION
    // ==========================================

    integer lx, ly;

    always_comb begin

        score_mask = 0;
        rgb_score = 3'b111;

        lx = 0;
        ly = 0;

        // Player 1 tens digit
        if (pixel_x >= 250 && pixel_x < 270 &&
            pixel_y >= 18 && pixel_y < 50) begin

            lx = pixel_x - 250;
            ly = pixel_y - 18;

            if (digit_pixel(p1_tens, lx, ly))
                score_mask = 1;
        end

        // Player 1 ones digit
        if (pixel_x >= 272 && pixel_x < 292 &&
            pixel_y >= 18 && pixel_y < 50) begin

            lx = pixel_x - 272;
            ly = pixel_y - 18;

            if (digit_pixel(p1_ones, lx, ly))
                score_mask = 1;
        end

        // Level label: L
        if (pixel_x >= 310 && pixel_x < 330 &&
            pixel_y >= 18 && pixel_y < 50) begin

            lx = pixel_x - 310;
            ly = pixel_y - 18;

            if (digit_pixel(4'd10, lx, ly))
                score_mask = 1;
        end

        // Level number
        if (pixel_x >= 332 && pixel_x < 352 &&
            pixel_y >= 18 && pixel_y < 50) begin

            lx = pixel_x - 332;
            ly = pixel_y - 18;

            if (digit_pixel(level_digit, lx, ly))
                score_mask = 1;
        end

        // Player 2 tens digit
        if (pixel_x >= 370 && pixel_x < 390 &&
            pixel_y >= 18 && pixel_y < 50) begin

            lx = pixel_x - 370;
            ly = pixel_y - 18;

            if (digit_pixel(p2_tens, lx, ly))
                score_mask = 1;
        end

        // Player 2 ones digit
        if (pixel_x >= 392 && pixel_x < 412 &&
            pixel_y >= 18 && pixel_y < 50) begin

            lx = pixel_x - 392;
            ly = pixel_y - 18;

            if (digit_pixel(p2_ones, lx, ly))
                score_mask = 1;
        end

    end

endmodule
