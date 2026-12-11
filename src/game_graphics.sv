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

    output logic [2:0] rgb_game
);

    localparam logic [2:0] PLAY = 3'b001;

    localparam logic [2:0] START     = 3'b000;
    localparam logic [2:0] GAME_OVER = 3'b010;

    // START image dimensions
    localparam int START_WIDTH  = 148;
    localparam int START_HEIGHT = 50;

    // GAME image dimensions
    localparam int GAME_WIDTH  = 119;
    localparam int GAME_HEIGHT = 54;

    // Image positions on the screen
    localparam int START_LEFT = 246;
    localparam int START_TOP  = 178;

    localparam int GAME_LEFT = 260;
    localparam int GAME_TOP  = 248;
    
    localparam logic [2:0] BLACK = 3'b000;
    localparam logic [2:0] WHITE = 3'b111;
    localparam logic [2:0] CYAN  = 3'b011;

    localparam int BORDER_WIDTH = 4;

   // table graphics
    logic small_paddles;

    logic [5:0] paddle_size;
    logic signed [12:0] paddle_radius;

    logic [9:0] goal_top;
    logic [9:0] goal_bottom;

    assign small_paddles = (level == 2'd3);

    assign paddle_size = small_paddles ?
                         PADDLE_SIZE_SMALL :
                         PADDLE_SIZE_NORMAL;

    assign paddle_radius = small_paddles ?
                            PADDLE_SIZE_SMALL/2 :
                            PADDLE_SIZE_NORMAL/2;

    assign goal_top = (level >= 2'd2) ?
        (SCREEN_HEIGHT-GOAL_HEIGHT_SMALL)/2 :
        (SCREEN_HEIGHT-GOAL_HEIGHT_NORMAL)/2;

    assign goal_bottom = (level >= 2'd2) ?
        (SCREEN_HEIGHT+GOAL_HEIGHT_SMALL)/2 :
        (SCREEN_HEIGHT+GOAL_HEIGHT_NORMAL)/2;

    logic visible;
    logic goal_opening;
    logic horizontal_border;
    logic vertical_border;
    logic center_line;

    logic [2:0] table_rgb;

    assign visible =
        (pixel_x < SCREEN_WIDTH) &&
        (pixel_y < SCREEN_HEIGHT);

    assign goal_opening =
        (pixel_y >= goal_top) &&
        (pixel_y < goal_bottom);

    assign horizontal_border =
        (pixel_y < BORDER_WIDTH) ||
        (pixel_y >= SCREEN_HEIGHT-BORDER_WIDTH);

    assign vertical_border =
        (pixel_x < BORDER_WIDTH) ||
        (pixel_x >= SCREEN_WIDTH-BORDER_WIDTH);

    assign center_line =
        (pixel_x >= SCREEN_WIDTH/2-1) &&
        (pixel_x <= SCREEN_WIDTH/2+1);

    //combinational logic to decide what color goes where
    // (not using a memory file for the table itself)
    always_comb begin

        table_rgb = BLACK;

        if (visible) begin

            table_rgb = CYAN;

            if (center_line || horizontal_border)
                table_rgb = WHITE;

            if (vertical_border) begin
                if (goal_opening)
                    table_rgb = BLACK;
                else
                    table_rgb = WHITE;
            end

        end

    end

    // we need to pipeline the background because the sprite information takes multiple
    // clock cycles to load so we made 6 stages so info arrives at the same time 

    logic [5:0] visible_pipe = 6'b0;
    logic [5:0] playing_pipe = 6'b0;
    logic [5:0] menu_pipe = 6'b0;

    logic [2:0] table_pipe [0:5];

    integer i;

    always_ff @(posedge clk) begin

        //shifts visibility info
        visible_pipe <= {visible_pipe[4:0], visible};

        playing_pipe <= {
            playing_pipe[4:0],
            (game_state == PLAY)
        };

        menu_pipe <= {
            menu_pipe[4:0],
            (game_state == START || game_state == GAME_OVER)
        };

        table_pipe[0] <= table_rgb;

        // delays table info
        for (i = 1; i < 6; i = i+1)
            table_pipe[i] <= table_pipe[i-1];

    end

    //need to find top left pixel because thats the first pixel

    logic signed [12:0] px_s1, py_s1;

    logic signed [12:0] p1_left_s1, p1_top_s1;
    logic signed [12:0] p2_left_s1, p2_top_s1;
    logic signed [12:0] puck_left_s1, puck_top_s1;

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

        size_s1  <= paddle_size;
        small_s1 <= small_paddles;

    end

  // store the distance from center to top left
    logic signed [12:0] p1_dx_s2, p1_dy_s2;
    logic signed [12:0] p2_dx_s2, p2_dy_s2;
    logic signed [12:0] puck_dx_s2, puck_dy_s2;

    logic [5:0] size_s2;
    logic small_s2;

    always_ff @(posedge clk) begin

        p1_dx_s2 <= px_s1 - p1_left_s1;
        p1_dy_s2 <= py_s1 - p1_top_s1;

        p2_dx_s2 <= px_s1 - p2_left_s1;
        p2_dy_s2 <= py_s1 - p2_top_s1;

        puck_dx_s2 <= px_s1 - puck_left_s1;
        puck_dy_s2 <= py_s1 - puck_top_s1;

        size_s2  <= size_s1;
        small_s2 <= small_s1;

    end

    // sprite boundary checks

    logic p1_inside_s3;
    logic p2_inside_s3;
    logic puck_inside_s3;

    logic [5:0] p1_x_s3, p1_y_s3;
    logic [5:0] p2_x_s3, p2_y_s3;

    logic [3:0] puck_x_s3, puck_y_s3;

    logic small_s3;

    always_ff @(posedge clk) begin

        // check if a pixel is in a sprite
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

  // build smaller paddle by sampling larger paddle

    logic [5:0] p1_local_x, p1_local_y;
    logic [5:0] p2_local_x, p2_local_y;

    logic [3:0] puck_local_x, puck_local_y;

    logic p1_inside_s4;
    logic p2_inside_s4;
    logic puck_inside_s4;

    always_ff @(posedge clk) begin

        p1_inside_s4   <= p1_inside_s3;
        p2_inside_s4   <= p2_inside_s3;
        puck_inside_s4 <= puck_inside_s3;

        if (small_s3) begin

            // Equivalent to floor(coordinate * 1.5)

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

    // pull mem files into ROM

    logic [3:0] p1_pixel;
    logic [3:0] p2_pixel;
    logic [3:0] puck_pixel;

    // START and GAME graphics

    logic [3:0] start_pixel;
    logic [3:0] game_pixel;

    // Coordinates inside the images
    logic [7:0] start_local_x;
    logic [5:0] start_local_y;

    logic [6:0] game_local_x;
    logic [5:0] game_local_y;
    
    // Check whether the current screen pixel is inside each image
    logic start_inside;
    logic game_inside;

    // Calculate image coordinates

    always_comb begin

        // Default values
        start_local_x = 0;
        start_local_y = 0;

        game_local_x = 0;
        game_local_y = 0;

        start_inside =
            (pixel_x >= START_LEFT) &&
            (pixel_x < START_LEFT + START_WIDTH) &&
            (pixel_y >= START_TOP) &&
            (pixel_y < START_TOP + START_HEIGHT);

        game_inside =
            (pixel_x >= GAME_LEFT) &&
            (pixel_x < GAME_LEFT + GAME_WIDTH) &&
            (pixel_y >= GAME_TOP) &&
            (pixel_y < GAME_TOP + GAME_HEIGHT);

        // START coordinates
        if (start_inside) begin

            start_local_x = pixel_x - START_LEFT;
            start_local_y = pixel_y - START_TOP;

    end

    // GAME coordinates
    if (game_inside) begin

        game_local_x = pixel_x - GAME_LEFT;
        game_local_y = pixel_y - GAME_TOP;

    end

end

    sprite_rom #(
        .WIDTH(48),
        .HEIGHT(48),
        .FILE_NAME("player1.mem")
    ) player1_rom (
        .clk(clk),
        .x(p1_local_x), // tells the rom which x value pixel to get
        .y(p1_local_y), // same here for y 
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

    // START graphic ROM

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


    // GAME graphic ROM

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

    // Delay the sprite boundary flags by two ROM pipeline stages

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
            start_inside
        };

        game_inside_pipe <= {
            game_inside_pipe[0],
            game_inside
        };

    end


// final game graphics output

// FINAL GAME GRAPHICS OUTPUT

always_comb begin

    // Default output is black
    rgb_game = BLACK;

    // Only draw inside the visible VGA screen
    if (visible_pipe[5]) begin

        // =====================================
        // START AND GAME OVER SCREENS
        // =====================================

        if (menu_pipe[5]) begin

            // Black background
            rgb_game = BLACK;

            // Draw START
            if (start_inside_pipe[1] && start_pixel[3])
                rgb_game = start_pixel[2:0];

            // Draw GAME
            if (game_inside_pipe[1] && game_pixel[3])
                rgb_game = game_pixel[2:0];

        end

        // =====================================
        // NORMAL GAMEPLAY
        // =====================================

        else begin

            // Draw the table
            rgb_game = table_pipe[5];

            if (playing_pipe[5]) begin

                // Draw Player 1
                if (p1_inside_pipe[1] && p1_pixel[3])
                    rgb_game = p1_pixel[2:0];

                // Draw Player 2
                if (p2_inside_pipe[1] && p2_pixel[3])
                    rgb_game = p2_pixel[2:0];

                // Draw puck
                if (puck_inside_pipe[1] && puck_pixel[3])
                    rgb_game = puck_pixel[2:0];

            end

        end

    end

end
endmodule


// finds the pixel in memory and returns color 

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

    // Stage 5: calculate and register address.

    always_ff @(posedge clk) begin

        valid_address <= (x < WIDTH && y < HEIGHT);

        if (WIDTH == 48)
            address <= (y_ext << 5) +
                       (y_ext << 4) + x_ext;

        else if (WIDTH == 16)
            address <= (y_ext << 4) + x_ext;

        else
            address <= y_ext * WIDTH + x_ext;

    end

    // Stage 6: read sprite memory.

    always_ff @(posedge clk) begin

        if (valid_address)
            pixel <= memory[address];
        else
            pixel <= 4'b0000;

    end

endmodule
