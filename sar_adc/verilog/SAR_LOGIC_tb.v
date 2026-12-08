`timescale 1 ns / 1 ps
`include "sar_defines.vh"

module SAR_LOGIC_tb;
    reg CLK = 1'b0;
    reg XRST = 1'b1;
    wire [`BIT_ADC-1:0] OUT;
    wire EOC;

    initial begin
        $dumpfile("wave_SAR_Logic.vcd");
        $dumpvars(0, DUT);
    end

    always #10 begin
        CLK <= ~CLK;
    end

    SAR_ADC DUT(
        .CLK  (CLK), 
        .XRST (XRST),
        .OUT  (OUT), 
        .EOC  (EOC)
    );

    initial begin
        #10
        XRST = 1'b0;
        #15
        XRST = 1'b1;

        #100000;
        $finish;
    end
endmodule
