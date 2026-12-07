module score_display (

    input logic clk,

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

    assign p1_tens = (p1_score >= 4'd10)
                     ? 4'd1 : 4'd0;

    assign p1_ones = (p1_score >= 4'd10)
                     ? p1_score - 4'd10 : p1_score;

    assign p2_tens = (p2_score >= 4'd10)
                     ? 4'd1 : 4'd0;

    assign p2_ones = (p2_score >= 4'd10)
                     ? p2_score - 4'd10 : p2_score;

    assign level_digit = (level == 2'd0)
                         ? 4'd1 : {2'b00, level};

    // ==========================================
    // 2. STAGE 1: SELECT CURRENT DIGIT
    // ==========================================

    logic [3:0] digit_s1;
    logic [4:0] lx_s1, ly_s1;
    logic active_s1;

    always_ff @(posedge clk) begin

        digit_s1 <= 4'd0;
        lx_s1 <= 5'd0;
        ly_s1 <= pixel_y[4:0] - 5'd18;
        active_s1 <= 1'b0;

        if (pixel_y >= 10'd18 &&
            pixel_y < 10'd50) begin

            if (pixel_x >= 10'd250 &&
                pixel_x < 10'd270) begin

                digit_s1 <= p1_tens;
                lx_s1 <= pixel_x[4:0] - 5'd26;
                active_s1 <= 1'b1;

            end
            else if (pixel_x >= 10'd272 &&
                     pixel_x < 10'd292) begin

                digit_s1 <= p1_ones;
                lx_s1 <= pixel_x[4:0] - 5'd16;
                active_s1 <= 1'b1;

            end
            else if (pixel_x >= 10'd310 &&
                     pixel_x < 10'd330) begin

                digit_s1 <= 4'd10;
                lx_s1 <= pixel_x[4:0] - 5'd22;
                active_s1 <= 1'b1;

            end
            else if (pixel_x >= 10'd332 &&
                     pixel_x < 10'd352) begin

                digit_s1 <= level_digit;
                lx_s1 <= pixel_x[4:0] - 5'd12;
                active_s1 <= 1'b1;

            end
            else if (pixel_x >= 10'd370 &&
                     pixel_x < 10'd390) begin

                digit_s1 <= p2_tens;
                lx_s1 <= pixel_x[4:0] - 5'd18;
                active_s1 <= 1'b1;

            end
            else if (pixel_x >= 10'd392 &&
                     pixel_x < 10'd412) begin

                digit_s1 <= p2_ones;
                lx_s1 <= pixel_x[4:0] - 5'd8;
                active_s1 <= 1'b1;

            end

        end

    end

    // ==========================================
    // 3. STAGE 2: SEVEN-SEGMENT DECODER
    // ==========================================

    logic [6:0] seg_s2;
    logic [4:0] lx_s2, ly_s2;
    logic active_s2;

    always_ff @(posedge clk) begin

        lx_s2 <= lx_s1;
        ly_s2 <= ly_s1;
        active_s2 <= active_s1;

        case (digit_s1)

            4'd0: seg_s2 <= 7'b1111110;
            4'd1: seg_s2 <= 7'b0110000;
            4'd2: seg_s2 <= 7'b1101101;
            4'd3: seg_s2 <= 7'b1111001;
            4'd4: seg_s2 <= 7'b0110011;
            4'd5: seg_s2 <= 7'b1011011;
            4'd6: seg_s2 <= 7'b1011111;
            4'd7: seg_s2 <= 7'b1110000;
            4'd8: seg_s2 <= 7'b1111111;
            4'd9: seg_s2 <= 7'b1111011;

            // Letter L
            4'd10: seg_s2 <= 7'b0001110;

            default: seg_s2 <= 7'b0000000;

        endcase

    end

    // ==========================================
    // 4. STAGE 3: PIXEL RENDERER
    // ==========================================

    assign rgb_score = 3'b111;

    always_ff @(posedge clk) begin

        score_mask <= 1'b0;

        if (active_s2) begin

            // Top
            if (seg_s2[6] &&
                lx_s2 >= 5'd5 &&
                lx_s2 < 5'd15 &&
                ly_s2 < 5'd3)
                score_mask <= 1'b1;

            // Upper right
            if (seg_s2[5] &&
                lx_s2 >= 5'd15 &&
                ly_s2 >= 5'd3 &&
                ly_s2 < 5'd15)
                score_mask <= 1'b1;

            // Lower right
            if (seg_s2[4] &&
                lx_s2 >= 5'd15 &&
                ly_s2 >= 5'd16 &&
                ly_s2 < 5'd28)
                score_mask <= 1'b1;

            // Bottom
            if (seg_s2[3] &&
                lx_s2 >= 5'd5 &&
                lx_s2 < 5'd15 &&
                ly_s2 >= 5'd28)
                score_mask <= 1'b1;

            // Lower left
            if (seg_s2[2] &&
                lx_s2 < 5'd5 &&
                ly_s2 >= 5'd16 &&
                ly_s2 < 5'd28)
                score_mask <= 1'b1;

            // Upper left
            if (seg_s2[1] &&
                lx_s2 < 5'd5 &&
                ly_s2 >= 5'd3 &&
                ly_s2 < 5'd15)
                score_mask <= 1'b1;

            // Middle
            if (seg_s2[0] &&
                lx_s2 >= 5'd5 &&
                lx_s2 < 5'd15 &&
                ly_s2 >= 5'd13 &&
                ly_s2 < 5'd17)
                score_mask <= 1'b1;

        end

    end

endmodule