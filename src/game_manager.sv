module game_manager #(
    parameter int NUM_LEVELS = 3,
    parameter int LEVEL_DURATION_SECONDS = 60,
    parameter int GAME_OVER_DURATION_SECONDS = 30
)(
    // Inputs
    input logic clk,
    input logic reset,
    input logic start_p1,
    input logic start_p2,
    input logic p1_scored,
    input logic p2_scored,
    input logic game_over,
    input logic frame_tick,

    // Outputs
    output logic play_en,
    output logic game_reset,
    output logic [1:0] level,
    output logic [2:0] game_state,
    output logic show_start,
    output logic show_game_over,
    output logic round_reset
);

//states: start, playing, score_pause, level_up, game_over



endmodule