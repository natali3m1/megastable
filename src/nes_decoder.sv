module input_decoder (

    input  logic [7:0] p1_buttons,
    input  logic [7:0] p2_buttons,

    output logic [3:0] p1_dir,
    output logic [3:0] p2_dir,

    output logic start_p1,
    output logic start_p2,

    output logic reset

);

    // Player 1 direction signals
    assign p1_dir[3] = ~p1_buttons[4]; // Up
    assign p1_dir[2] = ~p1_buttons[5]; // Down
    assign p1_dir[1] = ~p1_buttons[6]; // Left
    assign p1_dir[0] = ~p1_buttons[7]; // Right

    // Player 2 direction signals
    assign p2_dir[3] = ~p2_buttons[4]; // Up
    assign p2_dir[2] = ~p2_buttons[5]; // Down
    assign p2_dir[1] = ~p2_buttons[6]; // Left
    assign p2_dir[0] = ~p2_buttons[7]; // Right

    // Start button signals
    assign start_p1 = ~p1_buttons[3];
    assign start_p2 = ~p2_buttons[3];

    // reset buttons 
    assign reset = (~p1_buttons[2]) || (~p2_buttons[2]);

endmodule
