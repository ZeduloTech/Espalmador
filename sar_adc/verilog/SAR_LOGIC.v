// SAR ADC digital logic, originaly by ISHI-KAI project, modified to 10-bit by Egor
//
// COMP_OUT     : Comparator output after latching.
// DIGITAL_OUT  : Digitized data.
// COMP_CLK     : Clock signal input to the comparator.
// SC           : If HIGH connects the comparator-side terminal of the CDAC capacitor array to GND.
// SDAC         : BIT_ADC+1 switches determining whether Vref or GND is applied to the CDAC capacitance. 
//                If LOW connects to GND, if HIGH - to Vref. The MSB corresponds to the largest capacitance in the CDAC.
// EOC          : End of conversion signal, will be kept for a whole CONV_STATES cycle.
// CLK          : Input clock
// XRST         : Asynchronous reset signal

`include "sar_defines.vh"

module SAR_LOGIC(COMP_OUT, DIGITAL_OUT, COMP_CLK, SC, SDAC, EOC, CLK, XRST);
    input COMP_OUT;
    input CLK, XRST;
    output COMP_CLK, SC, EOC;
    output [`BIT_ADC-1:0] DIGITAL_OUT;
    output [`BIT_ADC:0] SDAC;

    reg COMP_CLK, SC, EOC;
    reg [`BIT_ADC-1:0] DIGITAL_OUT;
    reg [`BIT_ADC-2:0] DIGITAL_OUT_TMP;
    reg [`BIT_ADC:0] SDAC, SDAC_NEXT;
    reg [2:0] state;                // Should fit CONV_STATES
    reg [`AD_WIDTH-1:0] ADCount;    // Increments by 1 each time an A/D conversion is completed. 

    // State transition
    always @(posedge CLK or negedge XRST) begin
        if( XRST == `LOW ) begin
            state <= 0;
        end else if( state == `CONV_STATES-1 ) begin
            state <= 0;
        end else begin
            state <= state + 1;
        end
    end

    // FSM
    always @(posedge CLK or negedge XRST) begin
        if( XRST == `LOW ) begin
            DIGITAL_OUT <= 0;
            DIGITAL_OUT_TMP <= 0;
            COMP_CLK <= `LOW;
            SC <= `HIGH;
            EOC <= `LOW;
            SDAC <= 0;
            ADCount <= 0;
            SDAC_NEXT <= 1 << `BIT_ADC;  // only MSB is HIGH, meaning Vinn = Vref / 2
        end else if( state == 3'd0) begin
            // CDAC Reset, CLK@Comparator Low
            COMP_CLK <= `LOW;
            SC <= `HIGH;
            SDAC <= 0;
            // EOC <= `LOW;
        end else if( state == 3'd1) begin
            // Sc OFF(Vinn = Hi-Z)
            SC <= `LOW;
            // ref GEN.
            SDAC <= SDAC_NEXT;
        end else if( state == 3'd2) begin
            // CLK@Comparator High
            COMP_CLK <= `HIGH;
        end else if( state == 3'd3) begin
            SDAC_NEXT <= next_SDAC(COMP_OUT, ADCount, SDAC);
            if ( ADCount == `BIT_ADC - 1 ) begin
                EOC <= `HIGH;
                DIGITAL_OUT <= {DIGITAL_OUT_TMP[`BIT_ADC-2:0], COMP_OUT};
                DIGITAL_OUT_TMP <= 0;
                ADCount <= 0;
            end else begin
                EOC <= `LOW;
                DIGITAL_OUT_TMP <= {DIGITAL_OUT_TMP[`BIT_ADC-3:0], COMP_OUT};
                ADCount <= ADCount + 1;
            end
        end
    end

    // Determine next SDAC(SW state of CDAC) depenging on COMP_OUT(actually output of latch)
    function [`BIT_ADC:0] next_SDAC;
        input COMP_OUT;
        input [3:0] ADCount;
        input [`BIT_ADC:0] SDAC_now;

        if ( ADCount == `BIT_ADC - 1 ) begin    // LSB A/D converting now
            next_SDAC = 1 << `BIT_ADC;          // only MSB is HIGH, meaning Vinn = Vref / 2
        end else if( COMP_OUT == 0 ) begin
            next_SDAC = SDAC_now;
            next_SDAC[`BIT_ADC - ADCount] = 0;
            next_SDAC[`BIT_ADC - (ADCount + 1)] = 1;
        end else begin
            next_SDAC = SDAC_now;
            next_SDAC[`BIT_ADC - (ADCount + 1)] = 1;
        end

    endfunction
endmodule