
module paddle_control #(
    parameter int SCREEN_WIDTH = 640,
    parameter int SCREEN_HEIGHT = 480,
    parameter int PADDLE_RADIUS_NORMAL = 24,
    parameter int PADDLE_RADIUS_SMALL = 16,
    parameter int PADDLE_SPEED = 4
)(
    input logic clk,
    input logic reset,
    input logic frame_tick,
    input logic play_en,
    input logic game_reset,

    input logic [1:0] level,

    // [3] up, [2] down, [1] left, [0] right
    input logic [3:0] p1_dir,
    input logic [3:0] p2_dir,

    output logic [9:0] p1_x, //10 bits = 4'b1023
    output logic [9:0] p1_y,
    output logic [9:0] p2_x,
    output logic [9:0] p2_y,

    output logic signed [9:0] p1_vx,
    output logic signed [9:0] p1_vy,
    output logic signed [9:0] p2_vx,
    output logic signed [9:0] p2_vy
);

    logic [9:0] paddle_radius; //10 for consistency

    logic signed [9:0] next_p1_vx;
    logic signed [9:0] next_p1_vy;
    logic signed [9:0] next_p2_vx;
    logic signed [9:0] next_p2_vy;

    //paddle radius based on level
    always_comb begin
        if (level == 2'b11)
            paddle_radius = PADDLE_RADIUS_SMALL;
        else
            paddle_radius = PADDLE_RADIUS_NORMAL;
    end

    // next velocities
    always_comb begin

        next_p1_vx = 0;
        next_p1_vy = 0;
        next_p2_vx = 0;
        next_p2_vy = 0;

        if (play_en && !reset && !game_reset) begin

            // p1 horizontal

            if (p1_dir[0] && !p1_dir[1] &&
                p1_x < SCREEN_WIDTH/2 - paddle_radius - PADDLE_SPEED) //left, not right, on your side of the screen
                next_p1_vx = PADDLE_SPEED;

            else if (p1_dir[1] && !p1_dir[0] &&
                     p1_x > paddle_radius + PADDLE_SPEED)
                next_p1_vx = -PADDLE_SPEED;

            // p1 vertical

            if (p1_dir[2] && !p1_dir[3] && //positive down coordinate system
                p1_y < SCREEN_HEIGHT - paddle_radius - PADDLE_SPEED)
                next_p1_vy = PADDLE_SPEED;

            else if (p1_dir[3] && !p1_dir[2] &&
                     p1_y > paddle_radius + PADDLE_SPEED)
                next_p1_vy = -PADDLE_SPEED;

            // p2 horiz

            if (p2_dir[0] && !p2_dir[1] &&
                p2_x < SCREEN_WIDTH - paddle_radius - PADDLE_SPEED)
                next_p2_vx = PADDLE_SPEED;

            else if (p2_dir[1] && !p2_dir[0] &&
                     p2_x > SCREEN_WIDTH/2 + paddle_radius + PADDLE_SPEED)
                next_p2_vx = -PADDLE_SPEED;

            // p2 vert

            if (p2_dir[2] && !p2_dir[3] &&
                p2_y < SCREEN_HEIGHT - paddle_radius - PADDLE_SPEED)
                next_p2_vy = PADDLE_SPEED;

            else if (p2_dir[3] && !p2_dir[2] &&
                     p2_y > paddle_radius + PADDLE_SPEED)
                next_p2_vy = -PADDLE_SPEED;

        end
    end
    assign p1_vx = next_p1_vx <<< 4; //shifts by 4
    assign p1_vy = next_p1_vy <<< 4;
    assign p2_vx = next_p2_vx <<< 4;
    assign p2_vy = next_p2_vy <<< 4;

    // Update positions and registered velocities
    
    always_ff @(posedge clk) begin

        if (reset || game_reset) begin

            p1_x <= SCREEN_WIDTH / 4;
            p1_y <= SCREEN_HEIGHT / 2;

            p2_x <= 3 * SCREEN_WIDTH / 4;
            p2_y <= SCREEN_HEIGHT / 2;

        end

        else if (frame_tick) begin

            p1_x <= p1_x + next_p1_vx;
            p1_y <= p1_y + next_p1_vy;

            p2_x <= p2_x + next_p2_vx;
            p2_y <= p2_y + next_p2_vy;

        end
    end

endmodule
