
module top (

    input logic p1_nes_data,
    input logic p2_nes_data,

    output logic nes_latch,
    output logic nes_clk,

    output logic [2:0] vga_rgb,
    output logic hsync,
    output logic vsync
);

    // =================================================
    // 1. SYSTEM CLOCKS
    // =================================================

    logic clk;

    SB_HFOSC #(
        .CLKHF_DIV("0b01")
    ) hf (
        .CLKHFPU(1'b1),
        .CLKHFEN(1'b1),
        .CLKHF(clk)
    );

    logic [1:0] clk_div = 2'b00;
    logic game_clk;

    always_ff @(posedge clk)
        clk_div <= clk_div + 2'd1;

    assign game_clk = clk_div[1];

    // =================================================
    // 2. INTERNAL SIGNALS
    // =================================================

    logic [7:0] p1_buttons, p2_buttons;

    logic [3:0] p1_dir, p2_dir;

    logic start_p1, start_p2;

    logic p1_nes_latch, p1_nes_clk;
    logic p2_nes_latch, p2_nes_clk;

    logic reset;
    logic play_en;
    logic game_reset;

    logic [1:0] level;
    logic [2:0] game_state;

    logic show_start;
    logic show_game_over;
    logic show_start_overlay;
    logic new_game;

    logic [9:0] p1_x, p1_y;
    logic [9:0] p2_x, p2_y;

    logic signed [9:0] p1_vx, p1_vy;
    logic signed [9:0] p2_vx, p2_vy;

    logic signed [10:0] puck_x, puck_y;
    logic signed [9:0] puck_vx, puck_vy;

    logic collision_valid;
    logic signed [9:0] new_vx, new_vy;

    logic [1:0] goal_event;
    logic [1:0] goal_event_d;
    logic [1:0] score_event;

    logic [3:0] p1_score, p2_score;

    logic p1_wins, p2_wins, tie;

    logic serve_player;
    logic puck_reset;

    logic pixel_clk;

    logic [9:0] pixel_x, pixel_y;

    logic video_active;
    logic video_active_d;

    logic hsync_raw, vsync_raw;

    logic frame_tick_vga;
    logic frame_tick;

    logic frame_toggle = 1'b0;

    logic frame_sync1 = 1'b0;
    logic frame_sync2 = 1'b0;
    logic frame_sync_prev = 1'b0;

    logic [2:0] rgb_game;

    logic [2:0] rgb_score;
    logic [2:0] rgb_score_d;

    logic score_mask;
    logic score_mask_d;

    logic [3:0] p1_dir_sync1, p1_dir_game;
    logic [3:0] p2_dir_sync1, p2_dir_game;

    logic start_p1_sync1, start_p1_game;
    logic start_p2_sync1, start_p2_game;

    logic reset_sync1;
    logic reset_game;

    // =================================================
    // 3. NES CONTROLLERS
    // =================================================

    nes_controller controller_p1 (
        .clk(clk),
        .reset(reset),
        .nes_data(p1_nes_data),
        .nes_latch(p1_nes_latch),
        .nes_clk(p1_nes_clk),
        .buttons(p1_buttons)
    );

    nes_controller controller_p2 (
        .clk(clk),
        .reset(reset),
        .nes_data(p2_nes_data),
        .nes_latch(p2_nes_latch),
        .nes_clk(p2_nes_clk),
        .buttons(p2_buttons)
    );

    assign nes_latch = p1_nes_latch;
    assign nes_clk = p1_nes_clk;

    // =================================================
    // 4. INPUT DECODER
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
    // 5. CONTROLLER SYNCHRONIZATION
    // =================================================

    always_ff @(posedge game_clk) begin

        reset_sync1 <= reset;
        reset_game <= reset_sync1;

        p1_dir_sync1 <= p1_dir;
        p1_dir_game <= p1_dir_sync1;

        p2_dir_sync1 <= p2_dir;
        p2_dir_game <= p2_dir_sync1;

        start_p1_sync1 <= start_p1;
        start_p1_game <= start_p1_sync1;

        start_p2_sync1 <= start_p2;
        start_p2_game <= start_p2_sync1;

    end

    // =================================================
    // 6. VGA CONTROLLER
    // =================================================

    vga_controller vga (
        .clk(clk),
        .reset(reset),

        .pix_clk(pixel_clk),

        .pixel_x(pixel_x),
        .pixel_y(pixel_y),

        .video_active(video_active),
        .frame_tick(frame_tick_vga),

        .hsync(hsync_raw),
        .vsync(vsync_raw)
    );

    // =================================================
    // 7. FRAME TICK SYNCHRONIZATION
    // =================================================

    always_ff @(posedge pixel_clk) begin

        if (reset)
            frame_toggle <= 1'b0;

        else if (frame_tick_vga)
            frame_toggle <= ~frame_toggle;

    end

    always_ff @(posedge game_clk) begin

        if (reset_game) begin

            frame_sync1 <= 1'b0;
            frame_sync2 <= 1'b0;
            frame_sync_prev <= 1'b0;

        end
        else begin

            frame_sync1 <= frame_toggle;
            frame_sync2 <= frame_sync1;
            frame_sync_prev <= frame_sync2;

        end

    end

    assign frame_tick = frame_sync2 ^ frame_sync_prev;

    // =================================================
    // 8. GAME MANAGER
    // =================================================

    game_manager game (
        .clk(game_clk),
        .reset(reset_game),
        .frame_tick(frame_tick),

        .start_p1(start_p1_game),
        .start_p2(start_p2_game),

        .goal_event(goal_event),

        .play_en(play_en),
        .game_reset(game_reset),
        .puck_reset(puck_reset),

        .level(level),
        .game_state(game_state),

        .show_start(show_start),
        .show_game_over(show_game_over),

        .new_game(new_game),
        .serve_player(serve_player),

        .show_start_overlay(show_start_overlay)
    );

    // =================================================
    // 9. PADDLE CONTROL
    // =================================================

    paddle_control paddles (
        .clk(game_clk),
        .reset(reset_game),
        .frame_tick(frame_tick),

        .play_en(play_en),
        .game_reset(game_reset),

        .level(level),

        .p1_dir(p1_dir_game),
        .p2_dir(p2_dir_game),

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
    // 10. PUCK PHYSICS
    // =================================================

    puck_physics puck (
        .clk(game_clk),
        .reset(reset_game),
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
    // 11. COLLISION DETECTION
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
    // 12. GOAL EVENT EDGE DETECTION
    // =================================================

    always_ff @(posedge game_clk) begin

        if (reset_game) begin

            goal_event_d <= 2'b00;
            score_event <= 2'b00;

        end
        else begin

            goal_event_d <= goal_event;

            if (goal_event != 2'b00 &&
                goal_event_d == 2'b00)

                score_event <= goal_event;

            else

                score_event <= 2'b00;

        end

    end

    // =================================================
    // 13. SCORE MANAGER
    // =================================================

    score_manager #(
        .SCORE_WIDTH(4)
    ) scoring (
        .clk(game_clk),
        .reset(reset_game),

        .new_game(new_game),

        .p1_goal(score_event == 2'b01),
        .p2_goal(score_event == 2'b10),

        .game_over(show_game_over),

        .p1_score(p1_score),
        .p2_score(p2_score),

        .p1_wins(p1_wins),
        .p2_wins(p2_wins),
        .tie(tie)
    );

    // =================================================
    // 14. GAME-TO-GRAPHICS SNAPSHOT
    // =================================================

    logic snapshot_request = 1'b0;

    logic request_sync1 = 1'b0;
    logic request_sync2 = 1'b0;
    logic snapshot_ack = 1'b0;

    logic ack_sync1 = 1'b0;
    logic ack_sync2 = 1'b0;
    logic ack_previous = 1'b0;

    logic [9:0] p1_x_snapshot, p1_y_snapshot;
    logic [9:0] p2_x_snapshot, p2_y_snapshot;

    logic signed [10:0] puck_x_snapshot;
    logic signed [10:0] puck_y_snapshot;

    logic [1:0] level_snapshot;
    logic [2:0] state_snapshot;

    logic show_start_overlay_snapshot;

    logic [3:0] p1_score_snapshot;
    logic [3:0] p2_score_snapshot;

    logic [9:0] p1_x_display, p1_y_display;
    logic [9:0] p2_x_display, p2_y_display;

    logic signed [10:0] puck_x_display;
    logic signed [10:0] puck_y_display;

    logic [1:0] level_display;
    logic [2:0] state_display;

    logic show_start_overlay_display;

    logic [3:0] p1_score_display;
    logic [3:0] p2_score_display;

    // Request a snapshot during vertical blanking.

    always_ff @(posedge pixel_clk) begin

        if (pixel_x == 0 && pixel_y == 480 &&
            snapshot_request == ack_sync2)

            snapshot_request <= ~snapshot_request;

    end

    // Capture game-domain signals.

    always_ff @(posedge game_clk) begin

        request_sync1 <= snapshot_request;
        request_sync2 <= request_sync1;

        if (request_sync2 != snapshot_ack) begin

            p1_x_snapshot <= p1_x;
            p1_y_snapshot <= p1_y;

            p2_x_snapshot <= p2_x;
            p2_y_snapshot <= p2_y;

            puck_x_snapshot <= puck_x;
            puck_y_snapshot <= puck_y;

            level_snapshot <= level;
            state_snapshot <= game_state;

            show_start_overlay_snapshot <= show_start_overlay;

            p1_score_snapshot <= p1_score;
            p2_score_snapshot <= p2_score;

            snapshot_ack <= request_sync2;

        end

    end

    // Capture the stable snapshot in the pixel domain.

    always_ff @(posedge pixel_clk) begin

        ack_sync1 <= snapshot_ack;
        ack_sync2 <= ack_sync1;

        ack_previous <= ack_sync2;

        if (ack_sync2 != ack_previous) begin

            p1_x_display <= p1_x_snapshot;
            p1_y_display <= p1_y_snapshot;

            p2_x_display <= p2_x_snapshot;
            p2_y_display <= p2_y_snapshot;

            puck_x_display <= puck_x_snapshot;
            puck_y_display <= puck_y_snapshot;

            level_display <= level_snapshot;
            state_display <= state_snapshot;

            show_start_overlay_display <=
                show_start_overlay_snapshot;

            p1_score_display <= p1_score_snapshot;
            p2_score_display <= p2_score_snapshot;

        end

    end

    // =================================================
    // 15. GAME GRAPHICS
    // =================================================

    game_graphics graphics (
        .clk(pixel_clk),

        .pixel_x(pixel_x),
        .pixel_y(pixel_y),

        .p1_x(p1_x_display),
        .p1_y(p1_y_display),

        .p2_x(p2_x_display),
        .p2_y(p2_y_display),

        .puck_x(puck_x_display),
        .puck_y(puck_y_display),

        .level(level_display),
        .game_state(state_display),

        .show_start_overlay(show_start_overlay_display),

        .p1_score(p1_score_display),
        .p2_score(p2_score_display),

        .rgb_game(rgb_game)
    );

    // =================================================
    // 16. NORMAL SCORE DISPLAY
    // =================================================

    score_display score (
        .clk(pixel_clk),

        .pixel_x(pixel_x),
        .pixel_y(pixel_y),

        .p1_score(p1_score_display),
        .p2_score(p2_score_display),

        .level(level_display),

        .rgb_score(rgb_score),
        .score_mask(score_mask)
    );

    // =================================================
    // 17. VGA PIPELINE ALIGNMENT
    // =================================================

    logic [5:0] hsync_pipe = 6'b111111;
    logic [5:0] vsync_pipe = 6'b111111;

    logic [5:0] active_pipe = 6'b000000;
    logic [5:0] playing_pipe = 6'b000000;

    logic [1:0] score_mask_pipe = 2'b00;

    logic [2:0] score_rgb_s5 = 3'b000;
    logic [2:0] score_rgb_s6 = 3'b000;

    logic reset_pixel_meta = 1'b0;
    logic reset_pixel = 1'b0;

    always_ff @(posedge pixel_clk) begin

        reset_pixel_meta <= reset;
        reset_pixel <= reset_pixel_meta;

    end

    always_ff @(posedge pixel_clk) begin

        if (reset_pixel) begin

            hsync_pipe <= 6'b111111;
            vsync_pipe <= 6'b111111;

            active_pipe <= 6'b000000;
            playing_pipe <= 6'b000000;

            score_mask_pipe <= 2'b00;

            score_rgb_s5 <= 3'b000;
            score_rgb_s6 <= 3'b000;

        end
        else begin

            hsync_pipe <= {
                hsync_pipe[4:0], hsync_raw
            };

            vsync_pipe <= {
                vsync_pipe[4:0], vsync_raw
            };

            active_pipe <= {
                active_pipe[4:0], video_active
            };

            playing_pipe <= {
                playing_pipe[4:0],
                (state_display == 3'b001 ||
                state_display == 3'b010)
            };

            score_mask_pipe <= {
                score_mask_pipe[0], score_mask
            };

            score_rgb_s5 <= rgb_score;
            score_rgb_s6 <= score_rgb_s5;

        end

    end

    assign hsync = hsync_pipe[5];
    assign vsync = vsync_pipe[5];

    assign video_active_d = active_pipe[5];

    assign score_mask_d = score_mask_pipe[1];
    assign rgb_score_d = score_rgb_s6;

    // =================================================
    // 18. FINAL VGA RGB OUTPUT
    // =================================================

    always_comb begin

        vga_rgb = 3'b000;

        if (video_active_d) begin

            if (score_mask_d && playing_pipe[5])
                vga_rgb = rgb_score_d;

            else
                vga_rgb = rgb_game;

        end

    end

endmodule
