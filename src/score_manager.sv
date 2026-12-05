
module score_manager #(
    parameter int SCORE_WIDTH = 8
)(
    // Inputs
    input logic clk,
    input logic reset,
    input logic new_game,
    input logic p1_goal,
    input logic p2_goal,
    input logic game_over,

    // Outputs
    output logic [SCORE_WIDTH-1:0] p1_score,
    output logic [SCORE_WIDTH-1:0] p2_score,

    output logic p1_wins,
    output logic p2_wins,
    output logic tie
);

    // Update scores
    always_ff @(posedge clk) begin

        if (reset || new_game) begin

            p1_score <= 0;
            p2_score <= 0;

        end

        else begin

            // Player 1 scores
            if (p1_goal && !p2_goal)
                p1_score <= p1_score + 1'b1;

            // Player 2 scores
            else if (p2_goal && !p1_goal)
                p2_score <= p2_score + 1'b1;

        end

    end

    // Determine the winner after the game ends
    always_comb begin

        p1_wins = 0;
        p2_wins = 0;
        tie = 0;

        if (game_over) begin

            if (p1_score > p2_score)
                p1_wins = 1;

            else if (p2_score > p1_score)
                p2_wins = 1;

            else
                tie = 1;

        end

    end

endmodule
