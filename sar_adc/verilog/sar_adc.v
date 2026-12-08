// adc stub

(* blackbox *)
module SAR_ADC (
`ifdef USE_POWER_PINS
    inout  VDD,
    inout  VSS,
`endif
    input        VIN,
    input        CLK,
    input        XRST,
    output [5:0] OUT,
    output       EOC
);
endmodule
