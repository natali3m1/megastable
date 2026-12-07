/**
 * PLL configuration
 *
 * Input frequency:  48.000 MHz
 * Output frequency: 25.125 MHz
 */

module mypll (
    input  clock_in,
    output clock_out,
    output locked
);

    SB_PLL40_CORE #(
        .FEEDBACK_PATH("SIMPLE"),

		.DIVR(4'b0001),
		.DIVF(7'b1000010),
		.DIVQ(3'b101),
		.FILTER_RANGE(3'b001)

    ) pll_inst (
        .LOCK(locked),
        .RESETB(1'b1),
        .BYPASS(1'b0),

        .REFERENCECLK(clock_in),
        .PLLOUTCORE(clock_out)
    );

endmodule