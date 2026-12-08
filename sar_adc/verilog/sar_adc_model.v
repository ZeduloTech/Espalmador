 // ISHI KAI SAR ADC model wrapping the digital part and emulating the analog

 `timescale 1ns/1ps
 `default_nettype none

 `include "sar_defines.vh"

module SAR_ADC (
`ifdef USE_POWER_PINS
    inout VDD,
    inout VSS,
`endif
    input CLK,
    input XRST,
    output [`BIT_ADC-1:0] OUT,
    output EOC,
    inout VIN  // ignored in the model
);

wire COMP_CLK;
wire SC;
wire [`BIT_ADC:0] SDAC;
reg  COMP_OUT;

//  Digital ADC part 
SAR_LOGIC digital (
    .CLK(CLK),
    .XRST(XRST),
    .COMP_OUT(COMP_OUT),
    .COMP_CLK(COMP_CLK),
    .SC(SC),
    .EOC(EOC),
    .DIGITAL_OUT(OUT),
    .SDAC(SDAC)
    );

// Cyclic result table (sine)
localparam LUT_WDT = 16;
localparam LUT_LEN = 5;     // log2(entries)
reg [LUT_WDT-1:0] result_lut [0:2**LUT_LEN-1];
initial begin
    result_lut[0]  = 16'h8000;  result_lut[1]  = 16'h98f9;
    result_lut[2]  = 16'hb0fb;  result_lut[3]  = 16'hc71c;
    result_lut[4]  = 16'hda82;  result_lut[5]  = 16'hea6d;
    result_lut[6]  = 16'hf641;  result_lut[7]  = 16'hfd89;
    result_lut[8]  = 16'hffff;  result_lut[9]  = 16'hfd89;
    result_lut[10] = 16'hf641;  result_lut[11] = 16'hea6d;
    result_lut[12] = 16'hda82;  result_lut[13] = 16'hc71c;
    result_lut[14] = 16'hb0fb;  result_lut[15] = 16'h98f9;
    result_lut[16] = 16'h8000;  result_lut[17] = 16'h6707;
    result_lut[18] = 16'h4f05;  result_lut[19] = 16'h38e4;
    result_lut[20] = 16'h257e;  result_lut[21] = 16'h1593;
    result_lut[22] = 16'h09bf;  result_lut[23] = 16'h0277;
    result_lut[24] = 16'h0001;  result_lut[25] = 16'h0277;
    result_lut[26] = 16'h09bf;  result_lut[27] = 16'h1593;
    result_lut[28] = 16'h257e;  result_lut[29] = 16'h38e4;
    result_lut[30] = 16'h4f05;  result_lut[31] = 16'h6707;
 end

    // table entry the current conversion digitises.
    // Advances on a finished conversion, restarts from 0 on XRST.
    reg [LUT_LEN-1:0] cur_adc_word;

    always @(posedge EOC or negedge XRST) begin
        if (!XRST)
            cur_adc_word <= {LUT_LEN{1'b0}};
        else
            cur_adc_word <= cur_adc_word + 1'b1;
    end

    // Input voltage as a BIT_ADC+1 bit code, same scale as SDAC
    // (MSB = Vref/2), so the SAR search converges to the top BIT_ADC bits.
    wire [`BIT_ADC:0] vin_code = result_lut[cur_adc_word][LUT_WDT-1 -: `BIT_ADC+1];

    // analog part: comparator
    // Compares the CDAC output (SDAC) with the input on each comparator clock.
    // COMP_OUT = 1 when VIN > CDAC voltage. X while the CDAC is being reset
    // (SC = 1); SAR_LOGIC never samples it then.
    always @(posedge COMP_CLK or negedge XRST) begin
        if (!XRST)
            COMP_OUT <= 1'b0;
        else if (SC)
            COMP_OUT <= 1'bx;
        else
            COMP_OUT <= (SDAC > vin_code) ? 1'b0 : 1'b1;
    end

endmodule
`default_nettype wire
