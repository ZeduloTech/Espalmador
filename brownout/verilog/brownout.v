// brownout.v
// behavioural model for BOD analog macro 

`timescale 1ns/1ps

module brownout (
`ifdef USE_POWER_PINS
    	inout VDD,
    	inout VSS,
`endif
   	output bod_rst
);
	`ifdef FPGA
		assign bod_rst = 1'b1;
	`else
		reg brownout_event = 1'b0; //internal
		reg bod_rst_r = 1'b1; // no X at power-up, 1 from t=0

		assign bod_rst = bod_rst_r;

		// Assertion: output low immediately, cancel any peding release
		always @(posedge  brownout_event) begin
			disable hold_50ns;
			bod_rst_r = 1'b0;
		end

		// Deassertion: hold low for 50ns, then release
		always @(negedge brownout_event) begin: hold_50ns
			#50 bod_rst_r = 1'b1;
		end 
	`endif

endmodule
