module uncompensated_sctimer_wrapper (
    `ifdef USE_POWER_PINS
        inout VDD,
        inout VSS,
    `endif
    input  wire        A,
    input  wire        B,
    input  wire        rst_n,
    input  wire        extpulse,
    output wire [12:0] q_out
   );

// Instantiate the uncompensated_psTDC core block
(* KEEP = "TRUE", DONT_TOUCH = "TRUE" *)
    uncompensated_psTDC u_tdc(
        `ifdef USE_POWER_PINS
            .VDD       (VDD),
            .VSS       (VSS),
        `endif
        .RESET  (rst_n),
        .Q0     (q_out[0]),
        .Q1     (q_out[1]),
        .Q2     (q_out[2]),
        .Q3     (q_out[3]),
        .Q4     (q_out[4]),
        .Q5     (q_out[5]),
        .Q6     (q_out[6]),
        .Q7     (q_out[7]),
        .Q8     (q_out[8]),
        .Q9     (q_out[9]),
        .Q10    (q_out[10]),
        .Q11    (q_out[11]),
        .Q12    (q_out[12]),
        .A      (A),
        .B      (B),
        .ext_pulse(extpulse)
    );

endmodule
