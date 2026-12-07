
module top (

    // NES controller inputs
    input  logic p1_nes_data,
    input  logic p2_nes_data,
    output logic nes_latch,
    output logic nes_clk,

    // VGA outputs
    output logic [2:0] vga_rgb,
    output logic hsync,
    output logic vsync
);

logic clk;
SB_HFOSC #(
        .CLKHF_DIV("0b00")
    ) hf (
        .CLKHFPU(1'b1),
        .CLKHFEN(1'b1),
        .CLKHF(clk)
);

    // =================================================
    // 1. INTERNAL SIGNALS
    // =================================================

    // Controller signals
    logic [7:0] p1_buttons;
    logic [7:0] p2_buttons;

    logic [3:0] p1_dir;
    logic [3:0] p2_dir;

    logic start_p1;
    logic start_p2;

    logic p1_nes_latch, p1_nes_clk;
    logic p2_nes_latch, p2_nes_clk;

    // Game manager signals
    logic play_en;
    logic game_reset;
    logic [1:0] level;
    logic [2:0] game_state;
    logic show_start;
    logic show_game_over;
    logic new_game;
    logic [1:0] score_event;
    logic [1:0] goal_event_d;
    logic reset;

    // Paddle signals
    logic [9:0] p1_x, p1_y;
    logic [9:0] p2_x, p2_y;

    logic signed [9:0] p1_vx, p1_vy;
    logic signed [9:0] p2_vx, p2_vy;

    // Puck signals
    logic signed [10:0] puck_x, puck_y;
    logic signed [9:0] puck_vx, puck_vy;

    // Collision signals
    logic collision_valid;
    logic signed [9:0] new_vx, new_vy;
    logic [1:0] goal_event;

    // Scoring signals
    logic [3:0] p1_score;
    logic [3:0] p2_score;

    logic p1_wins;
    logic p2_wins;
    logic tie;

    // Puck serving
    logic serve_player;
    logic puck_reset;

    // VGA signals
    logic [9:0] pixel_x;
    logic [9:0] pixel_y;
    logic video_active;
    logic frame_tick;

    // Graphics signals
    logic [2:0] rgb_game;
    logic [2:0] rgb_score;
    logic score_mask;

    // =================================================
    // 2. NES CONTROLLERS
    // =================================================

    // Player 1 controller
    nes_controller controller_p1 (
        .clk(clk),
        .reset(reset),
        .nes_data(p1_nes_data),
        .nes_latch(p1_nes_latch),
        .nes_clk(p1_nes_clk),
        .buttons(p1_buttons)
    );

    // Player 2 controller
    nes_controller controller_p2 (
        .clk(clk),
        .reset(reset),
        .nes_data(p2_nes_data),
        .nes_latch(p2_nes_latch),
        .nes_clk(p2_nes_clk),
        .buttons(p2_buttons)
    );

    // Both controllers use the same timing.
    // We use Player 1's timing signals as the shared outputs.
    assign nes_latch = p1_nes_latch;
    assign nes_clk   = p1_nes_clk;


    // =================================================
    // 3. INPUT DECODER
    // =================================================

    input_decoder decoder (
        .p1_buttons(p1_buttons),
        .p2_buttons(p2_buttons),

        .p1_dir(p1_dir),
        .p2_dir(p2_dir),

        .start_p1(start_p1),
        .start_p2(start_p2),

        .reset(reset)
    );


    // =================================================
    // 4. VGA CONTROLLER
    // =================================================

    vga_controller vga (
        .clk(clk),
        .reset(reset),

        .pixel_x(pixel_x),
        .pixel_y(pixel_y),

        .video_active(video_active),
        .frame_tick(frame_tick),

        .hsync(hsync),
        .vsync(vsync)
    );


    // =================================================
    // 5. GAME MANAGER
    // =================================================

 
    game_manager game (
        .clk(clk),
        .reset(reset),
        .frame_tick(frame_tick),

        .start_p1(start_p1),
        .start_p2(start_p2),
        .goal_event(goal_event),

        .play_en(play_en),
        .game_reset(game_reset),
        .puck_reset(puck_reset),

        .level(level),
        .game_state(game_state),

        .show_start(show_start),
        .show_game_over(show_game_over),
        .new_game(new_game),
        .serve_player(serve_player)
    );



    // =================================================
    // 6. PADDLE CONTROL
    // =================================================

    paddle_control paddles (
        .clk(clk),
        .reset(reset),
        .frame_tick(frame_tick),

        .play_en(play_en),
        .game_reset(game_reset),

        .level(level),

        .p1_dir(p1_dir),
        .p2_dir(p2_dir),

        .p1_x(p1_x),
        .p1_y(p1_y),
        .p2_x(p2_x),
        .p2_y(p2_y),

        .p1_vx(p1_vx),
        .p1_vy(p1_vy),
        .p2_vx(p2_vx),
        .p2_vy(p2_vy)
    );


    // =================================================
    // 7. PUCK PHYSICS
    // =================================================


    puck_physics puck (
        .clk(clk),
        .reset(reset),
        .frame_tick(frame_tick),

        .play_en(play_en),
        .puck_reset(puck_reset),
        .serve_player(serve_player),

        .collision_valid(collision_valid),
        .new_vx(new_vx),
        .new_vy(new_vy),

        .puck_x(puck_x),
        .puck_y(puck_y),
        .puck_vx(puck_vx),
        .puck_vy(puck_vy)
    );


    // =================================================
    // 8. COLLISION DETECTION
    // =================================================

    collision_detection collision (
        .p1_x(p1_x),
        .p1_y(p1_y),
        .p1_vx(p1_vx),
        .p1_vy(p1_vy),

        .p2_x(p2_x),
        .p2_y(p2_y),
        .p2_vx(p2_vx),
        .p2_vy(p2_vy),

        .puck_x(puck_x),
        .puck_y(puck_y),
        .puck_vx(puck_vx),
        .puck_vy(puck_vy),

        .level(level),
        .play_en(play_en),

        .collision_valid(collision_valid),
        .new_vx(new_vx),
        .new_vy(new_vy),

        .goal_event(goal_event)
    );


    // =================================================
    // 9. SCORE MANAGER
    // =================================================

    score_manager #(
        .SCORE_WIDTH(4)
    ) scoring (
        .clk(clk),
        .reset(reset),
        .new_game(new_game),

        .p1_goal(goal_event == 2'b01),
        .p2_goal(goal_event == 2'b10),

        .game_over(show_game_over),

        .p1_score(p1_score),
        .p2_score(p2_score),

        .p1_wins(p1_wins),
        .p2_wins(p2_wins),
        .tie(tie)
    );


    // =================================================
    // 10. GAME GRAPHICS
    // =================================================

    game_graphics graphics (
        .pixel_x(pixel_x),
        .pixel_y(pixel_y),

        .p1_x(p1_x),
        .p1_y(p1_y),

        .p2_x(p2_x),
        .p2_y(p2_y),

        .puck_x(puck_x),
        .puck_y(puck_y),

        .level(level),
        .game_state(game_state),

        .rgb_game(rgb_game)
    );


    // =================================================
    // 11. SCORE DISPLAY
    // =================================================

    score_display score (
        .pixel_x(pixel_x),
        .pixel_y(pixel_y),

        .p1_score(p1_score),
        .p2_score(p2_score),

        .level(level),

        .rgb_score(rgb_score),
        .score_mask(score_mask)
    );


    // =================================================
    // 12. FINAL VGA RGB OUTPUT
    // =================================================

    always_comb begin

        vga_rgb = 3'b000;

        if (video_active) begin

            if (score_mask)
                vga_rgb = rgb_score;

            else
                vga_rgb = rgb_game;

        end

    end


    always_ff @(posedge clk) begin
        if (reset) begin
            goal_event_d <= 2'b00;
            score_event <= 2'b00;
        end
        else begin
            goal_event_d <= goal_event;

            if (goal_event != 2'b00 && goal_event_d == 2'b00)
                score_event <= goal_event;
            else
                score_event <= 2'b00;
        end
    end

endmodule
