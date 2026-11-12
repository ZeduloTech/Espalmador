// brownout_bb.v
// blackbox for synthesis

(* blackbox *)
module brownout (
`ifdef USE_POWER_PINS
	inout VDD,
	inout VSS,
`endif
	output bod_rst
);

endmodule
