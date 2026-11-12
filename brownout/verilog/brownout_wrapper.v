// brownout_wrapper.v
// BOD only resets once enble_reg = 1 , set by firmware

`timescale 1ns/1ps

module brownout_wrapper (
`ifdef USE_POWER_PINS
	inout VDD,
	inout VSS,
`endif
	input clk, 	    // WB clock
	input por_reset,    // POR
	input enable,       // WB reg
	output bodpor_reset // POR+BOD RESET, AL
);
	wire bod_out; // active low
	reg enable_reg;

	// intance of brownout verilog model
	brownout u_bod (
	`ifdef USE_POWER_PINS
		.VDD(VDD),
		.VSS(VSS),
	`endif
		.bod_rst(bod_out)
	);

	always @(posedge clk or negedge por_reset) begin
		if (!por_reset)
			enable_reg <= 1'b0;
		else if (enable)
			enable_reg <= 1'b1;
	end

	assign bodpor_reset = por_reset & (bod_out | ~enable_reg);

endmodule
