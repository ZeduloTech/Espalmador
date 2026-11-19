/*
 * Copyright (c) 2026 Zedulo Sweden AB
 * SPDX-License-Identifier: Apache-2.0
 */
/******************************************************************************** 
zTimer
 * Top-level integration of the clock-based timer (clk_timer), three
 * pulse-shrinking Time-to-Digital Converter (psTDC) implementations,
 * and an SPI interface for accessing and clearing measurement registers.
 
 The design includes:
 # 1. clk_timer:
 *    Receives the input clock and controls the measurement sequence.
 *    Start and stop events are triggered on the falling edge of their respective 
 *    control signals. The timer records the elapsed count between the two events.
 
 * 2. cla_counter24bit:
 *    A 24-bit Carry-look-ahead adder that handles the counting logic of the timer
 
 # 3. Uncompensated psTDC:
 *    A pulse-shrinking TDC implementation with a resolution of approximately 32.5 ps.
 
 # 4. Compensated psTDC:
 *    A compensated pulse-shrinking TDC implementation with a resolution of 
 *    approximately 22.7 ps.
 
 # 5. Improved digital TDC:
 *    An improved digital implementation with a resolution of approximately 28 ps.
 *    Its glue-layer output is ANDed with the external pulse (extpulse) to support 
 *    direct testing.
 
 Each TDC implementation incorporates its own glue-layer logic, which
 translates the timer control events into the active-low pulse required by the TDC.
 
 # 5. SPI interface:
 *    Provides access to the measurement registers, allowing stored 
 *    measurement results to be read and cleared.
 *    The three TDC implementations operate alongside the timer to support 
 *    comparison and evaluation of their respective measurement resolutions.
*********************************************************************************/

module ztimer #(
    parameter integer N_REGS = 4,
	parameter integer FLAT_COUNTER_REGISTERS = (N_REGS * 32)
)(
    `ifdef USE_POWER_PINS
        inout VDD,
        inout VSS,
    `endif
    input wire clk_i,
    input wire rst_ni,
    
    input wire cio_sck_i,
    input wire cio_csb_i,
    input wire cio_sd_i,
    output wire cio_sd_o,

    input wire start_i,
    input wire stop_i,
    input wire extpulse //to test sub-clock directly
);	 

    wire [31:0] t0_elapsed_time;
	 
    wire [FLAT_COUNTER_REGISTERS - 1:0] counters_i;
    wire [3:0] cnt_idx;
    wire cnt_rst_en;

    wire [12:0] sc_start_count;
    wire [12:0] sc_stop_count;
    wire [12:0] sc_direct_count;
	 
    reg sc_start_clear_n;
    reg sc_stop_clear_n;
    reg sc_direct_clear_n;

    wire clk_buffed;
    (* keep, dont_touch *) gf180mcu_as_sc_mcu7t3v3__clkbuff_8 clk_buf (
	    .A (clk_i),
	    .Y (clk_buffed)
    );
       
    always @(posedge clk_buffed or negedge rst_ni) begin
        if (!rst_ni) begin
            sc_start_clear_n  <= 1'b1;
            sc_stop_clear_n   <= 1'b1;
            sc_direct_clear_n <= 1'b1;
        end else begin
            if (cnt_rst_en && (cnt_idx == 4'd1)) sc_start_clear_n  <= ~sc_start_clear_n;
            if (cnt_rst_en && (cnt_idx == 4'd2)) sc_stop_clear_n   <= ~sc_stop_clear_n;
            if (cnt_rst_en && (cnt_idx == 4'd3)) sc_direct_clear_n <= ~sc_direct_clear_n;
        end
    end
    
    assign counters_i[0 * 32 +: 32] = t0_elapsed_time;
    assign counters_i[1 * 32 +: 32] = {sc_start_clear_n, 18'h0, sc_start_count};  //subclock start
    assign counters_i[2 * 32 +: 32] = {sc_stop_clear_n, 18'h0, sc_stop_count};   //subclock stop
    assign counters_i[3 * 32 +: 32] = {sc_direct_clear_n, 18'h0, sc_direct_count}; //direct subclock


    clk_timer u_timer_xtal (
		.clk_i         (clk_i),
		.rst_n         (rst_ni),
		.clear         (cnt_rst_en && (cnt_idx == 4'd0)),
		.start         (start_i),
		.stop          (stop_i),
		.elapsed_count (t0_elapsed_time)
	);


//sub-clock from start input to next rising edge of clock
	compensated_sctimer_wrapper sc_start(
	`ifdef USE_POWER_PINS
	    .VDD        (VDD),
        .VSS        (VSS),
    `endif
        .A          (start_i),
        .B          (clk_i),
        .rst_n      (sc_start_clear_n),
        .count      (sc_start_count)
    );


//sub-clock taking in external input/ from start and stop
	uncompensated_sctimer_wrapper sc_stop(
	`ifdef USE_POWER_PINS
	    .VDD        (VDD),
        .VSS        (VSS),
    `endif
        .A          (start_i),
        .B          (stop_i),
        .rst_n      (sc_direct_clear_n),
        .extpulse   (extpulse),
        .count      (sc_stop_count)
    );
  
  
//sub-clock from stop input to next rising edge of clock  
     shrinking_tdc_wrapper sc_direct(
     `ifdef USE_POWER_PINS
	    .VDD        (VDD),
        .VSS        (VSS),
     `endif
        .A          (stop_i),
        .B          (clk_i),
        .rst_n      (sc_stop_clear_n),
        .extpulse   (extpulse),
        .count      (sc_direct_count)
    );
    
	
    spi_device #(
	    .FLAT_COUNTER_REGISTERS (FLAT_COUNTER_REGISTERS),
	    .N_REGS (N_REGS)
	 ) spi_device (
        .clk_i      (clk_buffed),
        .rst_ni     (rst_ni),

        .cio_sck_i  (cio_sck_i),
        .cio_csb_i  (cio_csb_i),
        .cio_sd_i   (cio_sd_i),
        .cio_sd_o   (cio_sd_o),

        .counters_i (counters_i),
        .cnt_idx    (cnt_idx),
        .cnt_rst_en (cnt_rst_en)
    );

endmodule
