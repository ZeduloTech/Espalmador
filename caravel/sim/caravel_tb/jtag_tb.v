/*
 *  ZEDULO-FileCopyrightText: 2026  Samuel Napaa
 *
*/

`default_nettype none
`timescale 1 ns / 1 ps
`include "pinout.vh"
`include "defines.v"

module jtag_tb;
    parameter NUM_INPUT_PADS  = 4;
    parameter NUM_BIDIR_PADS  = 45;
    parameter NUM_ANALOG_PADS = 5;

    reg clock_r = 1'b0;
    reg rstb_r;
    reg power1;

    // inout ports need nets, not regs
    wire clock = clock_r;
    wire RSTB  = rstb_r;

    reg  jtag_tck = 1'b0;
    reg  jtag_tms = 1'b1;
    reg  jtag_tdi = 1'b0;

    wire [NUM_INPUT_PADS-1:0]  in_pads;
    wire [NUM_BIDIR_PADS-1:0]  bidir_pads;
    wire [NUM_ANALOG_PADS-1:0] analog_pads;

    assign (weak1, weak0) in_pads     = {NUM_INPUT_PADS{1'b0}};
    assign (weak1, weak0) analog_pads = {NUM_ANALOG_PADS{1'b0}};
    assign (weak1, weak0) bidir_pads  = {NUM_BIDIR_PADS{1'b0}};

    // JTAG taps
    assign bidir_pads[`PAD_JTAG_TCK] = jtag_tck;
    assign bidir_pads[`PAD_JTAG_TMS] = jtag_tms;
    assign bidir_pads[`PAD_JTAG_TDI] = jtag_tdi;

    wire jtag_tdo = bidir_pads[`PAD_JTAG_TDO];
 
    assign bidir_pads[3] = 1'b1;    // housekeeping CSB high
    assign bidir_pads[0] = 1'b0;    // debug mode off

    always #10.42 clock_r <= (clock_r === 1'b0);    // 48 MHz

    initial begin rstb_r = 1'b0; #1000; rstb_r = 1'b1; end
    initial begin power1 = 1'b0; #2000; power1 = 1'b1; end

    `define CHIP_TOP_HIER chip
    `include "sdf.vh"

    wire gpio = bidir_pads[13];

    chip_top chip (
        `ifdef USE_POWER_PINS
        .VDD(power1),
        .VSS(1'b0),
        `endif
        .clk_PAD(clock),
        .rst_n_PAD(RSTB),

        .input_PAD(in_pads),
        .bidir_PAD(bidir_pads),
        .analog_PAD(analog_pads)
    );

    localparam FLASH_IO2_CIO = 11;
    localparam FLASH_IO3_CIO = 12;

    spiflash #(
        .FILENAME({`HEX_PREFIX, "uart.hex"})
    ) spiflash (
        .csb(bidir_pads[`PAD_FLASH_CSB]),
        .clk(bidir_pads[`PAD_FLASH_CLK]),

        .io0(bidir_pads[`PAD_FLASH_IO0]),
        .io1(bidir_pads[`PAD_FLASH_IO1]),
        .io2(bidir_pads[FLASH_IO2_CIO]),  
        .io3(bidir_pads[FLASH_IO3_CIO])
    );

endmodule
`default_nettype wire
