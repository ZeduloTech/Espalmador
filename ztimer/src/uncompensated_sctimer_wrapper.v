module uncompensated_sctimer_wrapper (
    `ifdef USE_POWER_PINS
        inout VDD,
        inout VSS,
    `endif
    input  wire        A,
    input  wire        B,
    input  wire        rst_n,
    input  wire        extpulse,
    output wire [12:0] count
   );

// Instantiate the uncompensated_psTDC core block
(* KEEP = "TRUE", DONT_TOUCH = "TRUE" *)
    uncompensated_psTDC u_tdc(
        `ifdef USE_POWER_PINS
            .VDD       (VDD),
            .VSS       (VSS),
        `endif
        .RESET  (rst_n),
        .Q0     (count[0]),
        .Q1     (count[1]),
        .Q2     (count[2]),
        .Q3     (count[3]),
        .Q4     (count[4]),
        .Q5     (count[5]),
        .Q6     (count[6]),
        .Q7     (count[7]),
        .Q8     (count[8]),
        .Q9     (count[9]),
        .Q10    (count[10]),
        .Q11    (count[11]),
        .Q12    (count[12]),
        .A      (A),
        .B      (B),
        .ext_pulse(extpulse)
    );

endmodule
