module shrinking_tdc_wrapper (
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
   
// Instantiate the shrinking TDC core block   
(* KEEP = "TRUE", DONT_TOUCH = "TRUE" *)
     shrinking_tdc pstdc(
        `ifdef USE_POWER_PINS
            .VDD       (VDD),
            .VSS       (VSS),
        `endif
        .rst_n     (rst_n),
        .count     (count),
        .A         (A),
        .B         (B),
        .pulse_in  (extpulse)
    );

endmodule
