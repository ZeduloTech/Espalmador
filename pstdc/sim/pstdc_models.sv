// Behavioural sim model for psTDCs

`timescale 1 ns / 1 ps

`ifdef SIM
`ifdef SIM_FAST
`define INV_MULTIPLIER 8
`else
`define INV_MULTIPLIER 1
`endif


module sr_latch(
    input wire s,
    input wire r,
    output wire q,
    output wire qn
);

    assign q = ~(r & qn);
    assign qn = ~(s & q);

endmodule

module ss2p (
    input  wire A,
    input  wire B,
    input  wire rst_n,
    output wire pulse
);

    wire sr0_q;
    reg  stop_state;

    // Start-state latch
    sr_latch sr0 (
        .s(A),
        .r(rst_n),
        .q(sr0_q)
    );

    // B-controlled level-sensitive latch
    always_latch begin
        if (!rst_n)
            stop_state <= 1'b0;
        else if (!B)
            stop_state <= sr0_q;
    end

    // Active-low measurement pulse
    assign pulse = ~(sr0_q ^ stop_state);

endmodule

module inv_delay #(
    parameter MULT = 1
) (
    input  A,
    output reg Y
);

    always @(A) 
        if (MULT & 1)
            Y <= #(0.047*MULT) ~A;
        else
            Y <= #(0.047*MULT) A;

endmodule;


module ripple_counter #(
    parameter CNT_WDT   = 8
) (
    input   rst_n,
    input   clk,
    output  [CNT_WDT-1:0] count
);

    wire [CNT_WDT-1:0] Q;
    wire [CNT_WDT:0] ripple_clk;
    
    assign ripple_clk[0] = clk;
    
    genvar i;
    generate
    for (i=0; i<CNT_WDT; i=i+1) begin : stage
        (* keep, dont_touch *) gf180mcu_as_sc_mcu7t3v3__dfsrtp_2 dff (
            .CLK(ripple_clk[i]),
            .RN(rst_n),
            .SN(1'b1),
            .D(ripple_clk[i+1]),
            .Q(Q[i])
        );
        
        (* keep, dont_touch *) gf180mcu_as_sc_mcu7t3v3__inv_2 inv (
            .A(Q[i]),
            .Y(ripple_clk[i+1])
        );
        
        (* keep, dont_touch *) gf180mcu_as_sc_mcu7t3v3__buff_4 Qbuf (
            .A(Q[i]),
            .Y(count[i])
        );
    end
    endgenerate

endmodule

module shrink_unit #(
    parameter DLY_LEN   = 32,
    parameter real RES_NS = 0.030 // shrink per loop, rise+fall delay
) (
    input   rst_n,
    input   pulse_in,
    output  pulse_out
);

    wire to_start;
    reg [DLY_LEN:0] pulse_dly;
    
    assign pulse_out = pulse_dly[DLY_LEN];
    
    (* keep, dont_touch *) gf180mcu_as_sc_mcu7t3v3__nand2_4 rst_nand (
        .A(rst_n),
        .B(pulse_dly[DLY_LEN]),
        .Y(to_start)
    );

    (* keep, dont_touch *) gf180mcu_as_sc_mcu7t3v3__nand2_4 start_nand (
        .A(pulse_in),
        .B(to_start),
        .Y(pulse_dly[0])
    );
    
    // Simulation version
    
    reg shrinked;
    
    always @(pulse_dly[0]) begin
        if (pulse_dly[0])
            shrinked <= #(0.070 + RES_NS) 1'b1;
        else
            shrinked <= #0.070 1'b0;
    end;
    
    inv_delay dly0 (
        .A(shrinked),
        .Y(pulse_dly[1])
    );
        
    genvar i;
    generate
    for (i=1; i<`INV_MULTIPLIER; i=i+1) begin : dly1
        inv_delay inv (
            .A(pulse_dly[i]),
            .Y(pulse_dly[i+1])
        );
    end
    
    for (i=1; i<DLY_LEN/`INV_MULTIPLIER; i=i+1) begin : dly2
        inv_delay #(.MULT(`INV_MULTIPLIER)) inv (
            .A(pulse_dly[i*`INV_MULTIPLIER]),
            .Y(pulse_dly[(i+1)*`INV_MULTIPLIER])
        );
    end
    endgenerate

endmodule

module pstdc_core #(
    parameter CNT_WDT   = 13,
    parameter DLY_LEN   = 1024,
    parameter real RES_NS = 0.030
) (
    input   rst_n,
    input   pulse_in,
    output  [CNT_WDT-1:0] count
);

    wire pulse_out;
    
    shrink_unit #(
        .DLY_LEN(DLY_LEN),
	.RES_NS(RES_NS)
    ) shrink (
        .rst_n(rst_n),
        .pulse_in(pulse_in),
        .pulse_out(pulse_out)
    );
    
    ripple_counter #(
        .CNT_WDT(CNT_WDT)
    ) counter (
        .clk(pulse_out),
        .rst_n(rst_n),
        .count(count)
    );

endmodule

module uncompensated_psTDC (
`ifdef USE_POWER_PINS
	inout VDD,
	inout VSS,
`endif
	input A, B, RESET, ext_pulse,
	output Q0, Q1, Q2, Q3, Q4, Q5, Q6, Q7, Q8, Q9, Q10, Q11, Q12
);

	wire [12:0] q;
	wire pulse_n;
 
	ss2p gluelayer (
		.A(A), 
		.B(B), 
		.rst_n(RESET), 
		.pulse(pulse_n)
	);

	pstdc_core #(
		.RES_NS(0.0325)
	) core (
		.rst_n(RESET), 
		.pulse_in(pulse_n & ext_pulse), 
		.count(q)
	);

	assign {Q12, Q11, Q10, Q9, Q8, Q7, Q6, Q5, Q4, Q3, Q2, Q1, Q0} = q;
 

endmodule


module compensated_psTDC (
`ifdef USE_POWER_PINS
	inout VDD,
	inout VSS,
`endif
	input A, B, RESET,
	output Q0, Q1, Q2, Q3, Q4, Q5, Q6, Q7, Q8, Q9, Q10, Q11, Q12
);

	wire [12:0] q;
	wire pulse_n;

 
	ss2p gluelayer (
		.A(A), 
		.B(B), 
		.rst_n(RESET), 
		.pulse(pulse_n)
		);

	pstdc_core #(
		.RES_NS(0.0227)
	) core (
		.rst_n(RESET), 
		.pulse_in(pulse_n), 
		.count(q)
	);

	assign {Q12, Q11, Q10, Q9, Q8, Q7, Q6, Q5, Q4, Q3, Q2, Q1, Q0} = q;

endmodule

module shrinking_tdc (
`ifdef USE_POWER_PINS
	inout VDD,
	inout VSS,
`endif
	input A, B, rst_n,
	output [12:0] count
);
	wire pulse_n;
 
	ss2p gluelayer (
		.A(A), 
		.B(B), 
		.rst_n(rst_n), 
		.pulse(pulse_n)
	);

	pstdc_core #(
		.RES_NS(0.028)
	) core (
		.rst_n(rst_n), 
		.pulse_in(pulse_n), 
		.count(count)
	);
endmodule

`endif
