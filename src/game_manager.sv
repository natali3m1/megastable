
module game_manager #(
    parameter int NUM_LEVELS = 3,
    parameter int FRAME_RATE = 60,
    parameter int LEVEL_DURATION_SECONDS = 60,
    parameter int GAME_OVER_DURATION_SECONDS = 30
)(
    // Inputs
    input logic clk,
    input logic reset,
    input logic frame_tick,
    input logic start_p1,
    input logic start_p2,
    input logic [1:0] goal_event,

    // Outputs
    output logic play_en,
    output logic game_reset,
    output logic puck_reset,
    output logic [1:0] level,
    output logic [2:0] game_state,
    output logic show_start,
    output logic show_game_over,
    output logic new_game,
    output logic serve_player
    output logic show_start_overlay,
);

    // State definitions
    localparam logic [2:0] START     = 3'b000;
    localparam logic [2:0] PLAYING   = 3'b001;
    localparam logic [2:0] GAME_OVER = 3'b010;
    localparam int START_OVERLAY_FRAMES = 30;
    localparam int START_OVERLAY_COUNT_WIDTH =
        $clog2(START_OVERLAY_FRAMES + 1);
    logic [START_OVERLAY_COUNT_WIDTH-1:0] start_overlay_timer;

    // Timer calculations
    localparam int LEVEL_TICKS =
        FRAME_RATE * LEVEL_DURATION_SECONDS;

    localparam int GAME_OVER_TICKS =
        FRAME_RATE * GAME_OVER_DURATION_SECONDS;

    localparam int LEVEL_COUNT_WIDTH =
        (LEVEL_TICKS <= 1) ? 1 : $clog2(LEVEL_TICKS);

    localparam int GAME_OVER_COUNT_WIDTH =
        (GAME_OVER_TICKS <= 1) ? 1 : $clog2(GAME_OVER_TICKS);

    // Internal registers
    logic goal_latched;
    logic [2:0] state;

    logic [LEVEL_COUNT_WIDTH-1:0] level_timer;
    logic [GAME_OVER_COUNT_WIDTH-1:0] game_over_timer;

    // Output assignments
    assign game_state = state;
    assign play_en = (state == PLAYING);
    assign show_start = (state == START);
    assign show_game_over = (state == GAME_OVER);
    assign show_start_overlay = (start_overlay_timer != 0);

    // Main game manager
    always_ff @(posedge clk) begin

        if (reset) begin

            state <= START;
            level <= 1;
            new_game <= 0;

            level_timer <= 0;
            game_over_timer <= 0;

            game_reset <= 0;
            puck_reset <= 0;

            serve_player <= 0;  // Player 1 serves first
            goal_latched <= 1'b0;

            start_overlay_timer <= 0;

        end

        else begin

            // Default: one-cycle pulses
            new_game <= 0;
            game_reset <= 0;
            puck_reset <= 0;

            // Show START for 30 frames after a new game begins
            if (new_game) begin
                start_overlay_timer <= START_OVERLAY_FRAMES;
            end
            else if (frame_tick && start_overlay_timer != 0) begin
                start_overlay_timer <= start_overlay_timer - 1'b1;
            end

            // Process each goal only once
            if (goal_event == 2'b00) begin
                goal_latched <= 1'b0;
            end

            else if (!goal_latched) begin

                goal_latched <= 1'b1;
                puck_reset <= 1'b1;

                if (goal_event == 2'b01)
                    serve_player <= 1'b1;

                else if (goal_event == 2'b10)
                    serve_player <= 1'b0;

            end


            case (state)

                // START SCREEN
                START: begin

                    level <= 1;
                    level_timer <= 0;
                    game_over_timer <= 0;

                    if (start_p1 || start_p2) begin

                        state <= PLAYING;
                        game_reset <= 1;
                        puck_reset <= 1;
                        new_game <= 1;

                        serve_player <= 0;

                    end

                end


                // GAMEPLAY
                PLAYING: begin

                    if (frame_tick) begin

                        if (level_timer == LEVEL_TICKS - 1) begin

                            level_timer <= 0;

                            if (level < NUM_LEVELS) begin

                                level <= level + 1'b1;
                                game_reset <= 1;
                                puck_reset <= 1;

                            end

                            else begin

                                state <= GAME_OVER;
                                game_over_timer <= 0;

                            end

                        end

                        else begin

                            level_timer <= level_timer + 1'b1;

                        end

                    end

                end


                // GAME OVER SCREEN
                GAME_OVER: begin

                    if (frame_tick) begin

                        if (game_over_timer == GAME_OVER_TICKS - 1) begin

                            game_over_timer <= 0;
                            level_timer <= 0;
                            level <= 1;

                            state <= START;

                        end

                        else begin

                            game_over_timer <= game_over_timer + 1'b1;

                        end

                    end

                end


                // SAFETY DEFAULT
                default: begin

                    state <= START;
                    level <= 1;

                    level_timer <= 0;
                    game_over_timer <= 0;

                end

            endcase

        end

    end

endmodule
