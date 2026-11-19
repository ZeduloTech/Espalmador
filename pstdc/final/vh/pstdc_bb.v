// blackbox for pstdc macros

(* blackbox *)
module compensated_psTDC (
`ifdef USE_POWER_PINS
	inout VDD,
	inout VSS,
`endif
	input A,
	input B,
	input RESET,
	output Q0, Q1, Q2, Q3, Q4, Q5, Q6,
	output Q7, Q8, Q9, Q10, Q11, Q12
); 

endmodule

(* blackbox *)
module uncompensated_psTDC (
`ifdef USE_POWER_PINS
	inout VDD,
	inout VSS,
`endif
	input A,
	input B,
	input RESET,
	input ext_pulse,
	output Q0, Q1, Q2, Q3, Q4, Q5, Q6,
	output Q7, Q8, Q9, Q10, Q11, Q12
); 

endmodule 

(* blackbox *)
module shrinking_tdc (
`ifdef USE_POWER_PINS
	inout VDD,
	inout VSS,
`endif
	input A,
	input B,
	input rst_n,
	input pulse_in,
	output [12:0] count
); 

endmodule

