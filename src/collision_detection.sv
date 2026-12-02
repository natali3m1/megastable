module collision_detection #(
    parameter int SCREEN_WIDTH = 640,
    parameter int SCREEN_HEIGHT = 480,

    parameter int PUCK_RADIUS = 8,
    parameter int PADDLE_RADIUS_NORMAL = 24,
    parameter int PADDLE_RADIUS_SMALL = 16,

    parameter int GOAL_HEIGHT_NORMAL = 160,
    parameter int GOAL_HEIGHT_SMALL = 100,
    parameter int signed MAX_SPEED = 128
)(
    // Player 1 position and velocity
    input logic [9:0] p1_x,
    input logic [9:0] p1_y,
    input logic signed [9:0] p1_vx,
    input logic signed [9:0] p1_vy,

    // Player 2 position and velocity
    input logic [9:0] p2_x,
    input logic [9:0] p2_y,
    input logic signed [9:0] p2_vx,
    input logic signed [9:0] p2_vy,

    // Puck position and velocity
    input logic signed [10:0] puck_x,
    input logic signed [10:0] puck_y,
    input logic signed [9:0] puck_vx,
    input logic signed [9:0] puck_vy,

    // Game state
    input logic [1:0] level,
    input logic play_en,

    // Collision response
    output logic collision_valid,
    output logic signed [9:0] new_vx,
    output logic signed [9:0] new_vy,

    // Goal detection
    output logic [1:0] goal_event
);

logic signed [11:0] dx1;
logic signed [11:0] dy1;
logic signed [11:0] dx2;
logic signed [11:0] dy2;

assign dx1 = puck_x - $signed({1'b0,p1_x});
assign dy1 = puck_y - $signed({1'b0,p1_y});
assign dx2 = puck_x - $signed({1'b0,p2_x});
assign dy2 = puck_y - $signed({1'b0,p2_y});

logic [24:0] dist_sq1;
logic [24:0] dist_sq2;

assign dist_sq1 = dx1*dx1 + dy1*dy1;
assign dist_sq2 = dx2*dx2 + dy2*dy2;

logic p1_contact;
logic p2_contact;
localparam int SQ_SUM_NORMAL =
    (PADDLE_RADIUS_NORMAL + PUCK_RADIUS) *
    (PADDLE_RADIUS_NORMAL + PUCK_RADIUS);

localparam int SQ_SUM_SMALL =
    (PADDLE_RADIUS_SMALL + PUCK_RADIUS) *
    (PADDLE_RADIUS_SMALL + PUCK_RADIUS);

logic [24:0] SQ_SUM;

assign SQ_SUM = (level == 2'd3) ? SQ_SUM_SMALL : SQ_SUM_NORMAL;

assign p1_contact = (dist_sq1 <= SQ_SUM);
assign p2_contact = (dist_sq2 <= SQ_SUM);

logic signed [10:0] rvx1;
logic signed [10:0] rvy1;
logic signed [10:0] rvx2;
logic signed [10:0] rvy2;

assign rvx1 = puck_vx - p1_vx;
assign rvy1 = puck_vy - p1_vy;
assign rvx2 = puck_vx - p2_vx;
assign rvy2 = puck_vy - p2_vy;

logic signed [23:0] dot1;
logic signed [23:0] dot2;

assign dot1 = dx1*rvx1 + dy1*rvy1;
assign dot2 = dx2*rvx2 + dy2*rvy2;

logic p1_hit;
logic p2_hit;

assign p1_hit = (dot1 < 0 && p1_contact && play_en);
assign p2_hit = (dot2 < 0 && p2_contact && play_en);

logic signed [11:0] dx, dy;
logic signed [10:0] rvx, rvy;
logic signed [9:0] pad_vx, pad_vy;

always_comb begin
    dx = 0;
    dy = 0;
    rvx = 0;
    rvy = 0;
    pad_vx = 0;
    pad_vy = 0;

    if (p1_hit) begin
        dx = dx1;
        dy = dy1;
        rvx = rvx1;
        rvy = rvy1;
        pad_vx = p1_vx;
        pad_vy = p1_vy;
    end
    else if (p2_hit) begin
        dx = dx2;
        dy = dy2;
        rvx = rvx2;
        rvy = rvy2;
        pad_vx = p2_vx;
        pad_vy = p2_vy;
    end
end
logic [11:0] abs_dx, abs_dy;

assign abs_dx = (dx < 0) ? -dx : dx;
assign abs_dy = (dy < 0) ? -dy : dy;

logic [3:0] base_region;

always_comb begin
    if (10*abs_dy <= abs_dx) base_region = 4'd0;
    else if (10*abs_dy <= 3*abs_dx) base_region = 4'd1;
    else if (15*abs_dy <= 8*abs_dx) base_region = 4'd2;
    else if (11*abs_dy <= 9*abs_dx) base_region = 4'd3;
    else if (9*abs_dy  <= 11*abs_dx) base_region = 4'd4;
    else if (8*abs_dy  <= 15*abs_dx) base_region = 4'd5;
    else if (3*abs_dy  <= 10*abs_dx) base_region = 4'd6;
    else if (abs_dy   <= 10*abs_dx) base_region = 4'd7;
    else base_region = 4'd8;
end

logic [4:0] region;

always_comb begin
    region = base_region;

    if (dx >= '0 && dy >= '0) region = base_region;
    else if (dx < '0 && dy >= '0) region = 5'd16 - base_region;
    else if (dx < '0 && dy < '0) region = 5'd16 + base_region;
    else if (dx >= '0 && dy < '0) region = 6'd32 - base_region;
end

logic signed [9:0] C, S;

always_comb begin
    case (region[3:0])
        4'd0:  begin C =  10'sd256; S =  10'sd0;   end
        4'd1:  begin C =  10'sd237; S =  10'sd98;  end
        4'd2:  begin C =  10'sd181; S =  10'sd181; end
        4'd3:  begin C =  10'sd98;  S =  10'sd237; end
        4'd4:  begin C =  10'sd0;   S =  10'sd256; end
        4'd5:  begin C = -10'sd98;  S =  10'sd237; end
        4'd6:  begin C = -10'sd181; S =  10'sd181; end
        4'd7:  begin C = -10'sd237; S =  10'sd98;  end
        4'd8:  begin C = -10'sd256; S =  10'sd0;   end
        4'd9:  begin C = -10'sd237; S = -10'sd98;  end
        4'd10: begin C = -10'sd181; S = -10'sd181; end
        4'd11: begin C = -10'sd98;  S = -10'sd237; end
        4'd12: begin C =  10'sd0;   S = -10'sd256; end
        4'd13: begin C =  10'sd98;  S = -10'sd237; end
        4'd14: begin C =  10'sd181; S = -10'sd181; end
        4'd15: begin C =  10'sd237; S = -10'sd98;  end

        default: begin
            C = 10'sd256;
            S = 10'sd0;
        end
    endcase
end

logic signed [21:0] reflect_x, reflect_y;

assign reflect_x = -C*rvx - S*rvy;
assign reflect_y = -S*rvx + C*rvy;

logic signed [21:0] result_vx, result_vy;

assign result_vx = (reflect_x >>> 8) + pad_vx;
assign result_vy = (reflect_y >>> 8) + pad_vy;

logic signed [9:0] clamped_vx, clamped_vy;

always_comb begin
    if (result_vx > MAX_SPEED)
        clamped_vx = MAX_SPEED;
    else if (result_vx < -MAX_SPEED)
        clamped_vx = -MAX_SPEED;
    else
        clamped_vx = result_vx;

    if (result_vy > MAX_SPEED)
        clamped_vy = MAX_SPEED;
    else if (result_vy < -MAX_SPEED)
        clamped_vy = -MAX_SPEED;
    else
        clamped_vy = result_vy;
end



logic top_hit;
logic bottom_hit;
logic left_hit;
logic right_hit;
logic wall_x_hit;
logic wall_y_hit;

assign top_hit = (play_en && puck_y <= PUCK_RADIUS && puck_vy < 0);
assign bottom_hit = (play_en && (puck_y >= SCREEN_HEIGHT - PUCK_RADIUS) && puck_vy > 0);
assign left_hit = (play_en && puck_x <= PUCK_RADIUS && puck_vx < 0 && !in_goal_opening);
assign right_hit = (play_en && puck_x >= SCREEN_WIDTH - PUCK_RADIUS && puck_vx > 0 && !in_goal_opening);
assign wall_x_hit = left_hit || right_hit;
assign wall_y_hit = top_hit || bottom_hit;


logic signed [10:0] goal_height;
logic signed [10:0] goal_top;
logic signed [10:0] goal_bottom;

assign goal_height = (level >= 2'd2) ? GOAL_HEIGHT_SMALL : GOAL_HEIGHT_NORMAL;

assign goal_top = (SCREEN_HEIGHT - goal_height) / 2;
assign goal_bottom = (SCREEN_HEIGHT + goal_height) / 2;

logic in_goal_opening;

assign in_goal_opening = 
    (puck_y - PUCK_RADIUS >= goal_top) &&
    (puck_y + PUCK_RADIUS <= goal_bottom);


always_comb begin
    goal_event = 2'b00;

    if (play_en && in_goal_opening) begin
        if (puck_x - PUCK_RADIUS >= SCREEN_WIDTH)
            goal_event = 2'b01;
        else if (puck_x + PUCK_RADIUS <= 0)
            goal_event = 2'b10;
    end
end

always_comb begin
    collision_valid = 1'b0;
    new_vx = puck_vx;
    new_vy = puck_vy;

    if (play_en && goal_event == 2'b00) begin

        if (p1_hit || p2_hit) begin
            collision_valid = 1'b1;
            new_vx = clamped_vx;
            new_vy = clamped_vy;
        end

        if (wall_x_hit) begin
            collision_valid = 1'b1;
            new_vx = -puck_vx;
        end

        if (wall_y_hit) begin
            collision_valid = 1'b1;
            new_vy = -puck_vy;
        end
    end
end



endmodule