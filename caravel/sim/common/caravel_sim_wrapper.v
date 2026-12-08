// Simulation wrapper around chip_top to test Caravel

`timescale 1 ns / 1 ps
`default_nettype wire
`include "pinout.vh"
`include "defines.v"
    
module caravel #(
    parameter NUM_INPUT_PADS = 12,
    parameter NUM_BIDIR_PADS = 43,
    parameter NUM_ANALOG_PADS = 7
    ) (
    `ifdef USE_POWER_PINS
    inout VDD,        
    inout VSS,        
    `endif
    inout gpio,        
    inout [`MPRJ_IO_PADS-1:0] mprj_io,
    input clock,    
    input resetb,    
    
    inout flash_csb,
    inout flash_clk,
    inout flash_io0,
    inout flash_io1,
    inout flash_io2,
    inout flash_io3
);

    wire [NUM_INPUT_PADS-1:0] in_pads;
    wire [NUM_BIDIR_PADS-1:0] bidir_pads;
    wire [NUM_ANALOG_PADS-1:0] analog_pads;
    
    assign (weak1, weak0) in_pads = {NUM_INPUT_PADS{1'b0}};
    assign (weak1, weak0) analog_pads = {NUM_ANALOG_PADS{1'b0}};
    
    assign (weak1, weak0) bidir_pads[`PAD_JTAG_TCK] = 1'b0;
    assign (weak1, weak0) bidir_pads[`PAD_JTAG_TMS] = 1'b0;
    assign (weak1, weak0) bidir_pads[`PAD_JTAG_TDI] = 1'b0;

    chip_top chip (
        `ifdef USE_POWER_PINS
        .VDD(VDD),
        .VSS(VSS),
        `endif
    
        .clk_PAD(clock),
        .rst_n_PAD(resetb),

        .input_PAD(in_pads),
        .bidir_PAD({bidir_pads[NUM_BIDIR_PADS-1:`PAD_CARAVEL_END+1], flash_io1, flash_io0, flash_clk, flash_csb, gpio, flash_io3, flash_io2 , mprj_io[`MPRJ_IO_PADS-3:`MPRJ_IO_PADS-`MPRJ_TO_CARAVEL_HI], mprj_io[`MPRJ_TO_CARAVEL_LO-1:0]}),
        .analog_PAD(analog_pads)
    );
    

endmodule
