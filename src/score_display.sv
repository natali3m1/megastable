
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
    // 1. COLORS
    // ==========================================

    localparam logic [2:0] BLACK  = 3'b000;
    localparam logic [2:0] BLUE   = 3'b001;
    localparam logic [2:0] CYAN   = 3'b011;
    localparam logic [2:0] RED    = 3'b100;
    localparam logic [2:0] YELLOW = 3'b110;
    localparam logic [2:0] WHITE  = 3'b111;

    // ==========================================
    // 2. CHARACTER IDENTIFIERS
    // ==========================================

    localparam logic [4:0] CHAR_P = 5'd10;
    localparam logic [4:0] CHAR_L = 5'd11;
    localparam logic [4:0] CHAR_A = 5'd12;
    localparam logic [4:0] CHAR_Y = 5'd13;
    localparam logic [4:0] CHAR_E = 5'd14;
    localparam logic [4:0] CHAR_R = 5'd15;
    localparam logic [4:0] CHAR_V = 5'd16;

    localparam logic [4:0] SPACE = 5'd31;

    // ==========================================
    // 3. FONT ROM
    // ==========================================

    // Each character has eight rows.
    // Each row contains eight pixels.
    //
    // 32 characters x 8 rows = 256 addresses.
    //
    // Synchronous reading allows Yosys to
    // infer block RAM instead of large
    // combinational decoding circuits.

    (* ram_style = "block" *)
    logic [7:0] font_rom [0:255];

    integer i;

    initial begin

        for (i = 0; i < 256; i = i + 1)
            font_rom[i] = 8'b00000000;

        // ======================================
        // NUMBER 0
        // ======================================

        font_rom[0] = 8'b00111100;
        font_rom[1] = 8'b01100110;
        font_rom[2] = 8'b01100110;
        font_rom[3] = 8'b01100110;
        font_rom[4] = 8'b01100110;
        font_rom[5] = 8'b01100110;
        font_rom[6] = 8'b00111100;

        // NUMBER 1

        font_rom[8]  = 8'b00011000;
        font_rom[9]  = 8'b00111000;
        font_rom[10] = 8'b00011000;
        font_rom[11] = 8'b00011000;
        font_rom[12] = 8'b00011000;
        font_rom[13] = 8'b00011000;
        font_rom[14] = 8'b01111110;

        // NUMBER 2

        font_rom[16] = 8'b00111100;
        font_rom[17] = 8'b01100110;
        font_rom[18] = 8'b00000110;
        font_rom[19] = 8'b00001100;
        font_rom[20] = 8'b00110000;
        font_rom[21] = 8'b01100000;
        font_rom[22] = 8'b01111110;

        // NUMBER 3

        font_rom[24] = 8'b00111100;
        font_rom[25] = 8'b01100110;
        font_rom[26] = 8'b00000110;
        font_rom[27] = 8'b00011100;
        font_rom[28] = 8'b00000110;
        font_rom[29] = 8'b01100110;
        font_rom[30] = 8'b00111100;

        // NUMBER 4

        font_rom[32] = 8'b00001100;
        font_rom[33] = 8'b00011100;
        font_rom[34] = 8'b00101100;
        font_rom[35] = 8'b01001100;
        font_rom[36] = 8'b01111110;
        font_rom[37] = 8'b00001100;
        font_rom[38] = 8'b00001100;

        // NUMBER 5

        font_rom[40] = 8'b01111110;
        font_rom[41] = 8'b01100000;
        font_rom[42] = 8'b01100000;
        font_rom[43] = 8'b01111100;
        font_rom[44] = 8'b00000110;
        font_rom[45] = 8'b01100110;
        font_rom[46] = 8'b00111100;

        // NUMBER 6

        font_rom[48] = 8'b00111100;
        font_rom[49] = 8'b01100000;
        font_rom[50] = 8'b01100000;
        font_rom[51] = 8'b01111100;
        font_rom[52] = 8'b01100110;
        font_rom[53] = 8'b01100110;
        font_rom[54] = 8'b00111100;

        // NUMBER 7

        font_rom[56] = 8'b01111110;
        font_rom[57] = 8'b00000110;
        font_rom[58] = 8'b00001100;
        font_rom[59] = 8'b00011000;
        font_rom[60] = 8'b00110000;
        font_rom[61] = 8'b00110000;
        font_rom[62] = 8'b00110000;

        // NUMBER 8

        font_rom[64] = 8'b00111100;
        font_rom[65] = 8'b01100110;
        font_rom[66] = 8'b01100110;
        font_rom[67] = 8'b00111100;
        font_rom[68] = 8'b01100110;
        font_rom[69] = 8'b01100110;
        font_rom[70] = 8'b00111100;

        // NUMBER 9

        font_rom[72] = 8'b00111100;
        font_rom[73] = 8'b01100110;
        font_rom[74] = 8'b01100110;
        font_rom[75] = 8'b00111110;
        font_rom[76] = 8'b00000110;
        font_rom[77] = 8'b00000110;
        font_rom[78] = 8'b00111100;

        // LETTER P

        font_rom[80] = 8'b01111100;
        font_rom[81] = 8'b01100110;
        font_rom[82] = 8'b01100110;
        font_rom[83] = 8'b01111100;
        font_rom[84] = 8'b01100000;
        font_rom[85] = 8'b01100000;
        font_rom[86] = 8'b01100000;

        // LETTER L

        font_rom[88] = 8'b01100000;
        font_rom[89] = 8'b01100000;
        font_rom[90] = 8'b01100000;
        font_rom[91] = 8'b01100000;
        font_rom[92] = 8'b01100000;
        font_rom[93] = 8'b01100000;
        font_rom[94] = 8'b01111110;

        // LETTER A

        font_rom[96]  = 8'b00111100;
        font_rom[97]  = 8'b01100110;
        font_rom[98]  = 8'b01100110;
        font_rom[99]  = 8'b01111110;
        font_rom[100] = 8'b01100110;
        font_rom[101] = 8'b01100110;
        font_rom[102] = 8'b01100110;

        // LETTER Y

        font_rom[104] = 8'b01100110;
        font_rom[105] = 8'b01100110;
        font_rom[106] = 8'b00111100;
        font_rom[107] = 8'b00011000;
        font_rom[108] = 8'b00011000;
        font_rom[109] = 8'b00011000;
        font_rom[110] = 8'b00011000;

        // LETTER E

        font_rom[112] = 8'b01111110;
        font_rom[113] = 8'b01100000;
        font_rom[114] = 8'b01100000;
        font_rom[115] = 8'b01111100;
        font_rom[116] = 8'b01100000;
        font_rom[117] = 8'b01100000;
        font_rom[118] = 8'b01111110;

        // LETTER R

        font_rom[120] = 8'b01111100;
        font_rom[121] = 8'b01100110;
        font_rom[122] = 8'b01100110;
        font_rom[123] = 8'b01111100;
        font_rom[124] = 8'b01101100;
        font_rom[125] = 8'b01100110;
        font_rom[126] = 8'b01100110;

        // LETTER V

        font_rom[128] = 8'b01100110;
        font_rom[129] = 8'b01100110;
        font_rom[130] = 8'b01100110;
        font_rom[131] = 8'b01100110;
        font_rom[132] = 8'b01100110;
        font_rom[133] = 8'b00111100;
        font_rom[134] = 8'b00011000;

    end

    // ==========================================
    // 4. SCORE CONVERSION
    // ==========================================

    logic [4:0] p1_tens;
    logic [4:0] p1_ones;

    logic [4:0] p2_tens;
    logic [4:0] p2_ones;

    logic [4:0] level_digit;

    assign p1_tens =
        (p1_score >= 4'd10) ? 5'd1 : 5'd0;

    assign p1_ones =
        (p1_score >= 4'd10) ?
        {1'b0,p1_score} - 5'd10 :
        {1'b0,p1_score};

    assign p2_tens =
        (p2_score >= 4'd10) ? 5'd1 : 5'd0;

    assign p2_ones =
        (p2_score >= 4'd10) ?
        {1'b0,p2_score} - 5'd10 :
        {1'b0,p2_score};

    assign level_digit =
        (level == 2'd0) ?
        5'd1 : {3'b000,level};

     // ==========================================
    // 5. COMPACT SCOREBOARD GEOMETRY
    // ==========================================

    logic panel;

    logic [2:0] background;
    logic [2:0] foreground;

    logic [4:0] character;

    logic [2:0] font_x;
    logic [2:0] font_y;

    always_comb begin

        panel = 1'b0;

        background = BLACK;
        foreground = WHITE;

        character = SPACE;

        font_x = 3'd0;
        font_y = 3'd0;

        // Compact scoreboard:
        // Width  = 256 pixels
        // Height = 48 pixels

        if (pixel_x >= 10'd192 &&
            pixel_x < 10'd448 &&
            pixel_y >= 10'd16 &&
            pixel_y < 10'd64) begin

            panel = 1'b1;

            // White outer border.

            if (pixel_x == 10'd192 ||
                pixel_x == 10'd447 ||
                pixel_y == 10'd16 ||
                pixel_y == 10'd63)

                background = WHITE;

            // Colored top accents.

            else if (pixel_y < 10'd19) begin

                if (pixel_x < 10'd288)
                    background = RED;

                else if (pixel_x < 10'd352)
                    background = YELLOW;

                else
                    background = BLUE;

            end

            // Vertical separators.

            else if (pixel_x == 10'd288 ||
                     pixel_x == 10'd351)

                background = CYAN;

            // ==================================
            // SMALL PLAYER AND LEVEL LABELS
            // ==================================

            // Native 8x8 font.
            // No scaling required.

            if (pixel_y >= 10'd24 &&
                pixel_y < 10'd32) begin

                font_x = pixel_x[2:0];
                font_y = pixel_y[2:0];

                case (pixel_x[8:3])

                    // PLAYER 1

                    6'd26: character = CHAR_P;
                    6'd27: character = CHAR_L;
                    6'd28: character = CHAR_A;
                    6'd29: character = CHAR_Y;
                    6'd30: character = CHAR_E;
                    6'd31: character = CHAR_R;
                    6'd33: character = 5'd1;

                    // LEVEL

                    6'd37: character = CHAR_L;
                    6'd38: character = CHAR_E;
                    6'd39: character = CHAR_V;
                    6'd40: character = CHAR_E;
                    6'd41: character = CHAR_L;

                    // PLAYER 2

                    6'd46: character = CHAR_P;
                    6'd47: character = CHAR_L;
                    6'd48: character = CHAR_A;
                    6'd49: character = CHAR_Y;
                    6'd50: character = CHAR_E;
                    6'd51: character = CHAR_R;
                    6'd53: character = 5'd2;

                    default: character = SPACE;

                endcase

                if (pixel_x >= 10'd288 &&
                    pixel_x < 10'd352)

                    foreground = YELLOW;

            end

            // ==================================
            // SCORE NUMBERS
            // ==================================

            // 32x32 character cells.
            // Each font pixel is enlarged 4x.
            //
            // Uses bit selection instead of
            // multiplication or division.

            else if (pixel_y >= 10'd32) begin

                font_y = pixel_y[4:2];

                // Player 1 tens.
                // X = 208 to 239

                if (pixel_x >= 10'd208 &&
                    pixel_x < 10'd240) begin

                    character = p1_tens;

                    font_x =
                        pixel_x[4:2] ^ 3'b100;

                end

                // Player 1 ones.
                // X = 240 to 271

                else if (pixel_x >= 10'd240 &&
                         pixel_x < 10'd272) begin

                    character = p1_ones;

                    font_x =
                        pixel_x[4:2] ^ 3'b100;

                end

                // Level.
                // X = 304 to 335

                else if (pixel_x >= 10'd304 &&
                         pixel_x < 10'd336) begin

                    character = level_digit;

                    font_x =
                        pixel_x[4:2] ^ 3'b100;

                    foreground = YELLOW;

                end

                // Player 2 tens.
                // X = 368 to 399

                else if (pixel_x >= 10'd368 &&
                         pixel_x < 10'd400) begin

                    character = p2_tens;

                    font_x =
                        pixel_x[4:2] ^ 3'b100;

                end

                // Player 2 ones.
                // X = 400 to 431

                else if (pixel_x >= 10'd400 &&
                         pixel_x < 10'd432) begin

                    character = p2_ones;

                    font_x =
                        pixel_x[4:2] ^ 3'b100;

                end

            end

        end

    end

    // ==========================================
    // 6. PIPELINE STAGE 1: ROM ADDRESS
    // ==========================================

    logic [7:0] address_s1;
    logic [2:0] column_s1;

    logic panel_s1;

    logic [2:0] bg_s1;
    logic [2:0] fg_s1;

    always_ff @(posedge clk) begin

        // Character number x 8 + row.
        // Concatenation performs this without
        // arithmetic hardware.

        address_s1 <= {character,font_y};

        column_s1 <= font_x;

        panel_s1 <= panel;

        bg_s1 <= background;
        fg_s1 <= foreground;

    end

    // ==========================================
    // 7. PIPELINE STAGE 2: READ FONT ROM
    // ==========================================

    logic [7:0] row_s2;
    logic [2:0] column_s2;

    logic panel_s2;

    logic [2:0] bg_s2;
    logic [2:0] fg_s2;

    always_ff @(posedge clk) begin

        row_s2 <= font_rom[address_s1];

        column_s2 <= column_s1;

        panel_s2 <= panel_s1;

        bg_s2 <= bg_s1;
        fg_s2 <= fg_s1;

    end

    // ==========================================
    // 8. PIPELINE STAGE 3: SELECT PIXEL
    // ==========================================

    logic font_pixel_s3;
    logic panel_s3;

    logic [2:0] bg_s3;
    logic [2:0] fg_s3;

    always_ff @(posedge clk) begin

        font_pixel_s3 <= row_s2[~column_s2];

        panel_s3 <= panel_s2;

        bg_s3 <= bg_s2;
        fg_s3 <= fg_s2;

    end

    // ==========================================
    // 9. PIPELINE STAGE 4: FINAL COLOR
    // ==========================================

    always_ff @(posedge clk) begin

        score_mask <= panel_s3;

        if (font_pixel_s3)
            rgb_score <= fg_s3;

        else
            rgb_score <= bg_s3;

    end

endmodule
