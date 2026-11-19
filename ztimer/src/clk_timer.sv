/*
 * Copyright (c) 2026 Zedulo Sweden AB
 * SPDX-License-Identifier: Apache-2.0
 */
/*********************************************************************
// This module takes an input clock, and instantiates the 24-bit carry-look-ahead
// module for the counting logic.
// The start and stop signals trigger on the falling edge.
// It outputs an elapsed count corresponding to timed interval 
**********************************************************************/
`timescale 1ns/1ps
module clk_timer (
    input  wire clk_i,
    input  wire rst_n,
    input  wire clear,
    input  wire start,
    input  wire stop,
    output reg [31:0] elapsed_count
);

	reg measuring;
	reg stop_prev; // To store the previous state of the stop signal
	wire [23:0] count;

	cla_counter_24bit uut (
        .clk(clk_i),
        .rst_n(rst_n),
		.clear(clear),
        .en(measuring),
        .count(count)
    );
	
	// Start / stop control
    always @(posedge clk_i or negedge rst_n) begin
        if (!rst_n) begin
            measuring     <= 1'b0;
            elapsed_count <= 32'd0;
            stop_prev     <= 1'b0;
        end else begin
            // Store the current start/stop signal to compare on the next clock
            stop_prev <= stop;
            
            if (clear == 1) begin
                elapsed_count <= 32'd0;
            end
            // Measuring now triggered on the negative edge of start
            else if (start == 0 && measuring == 0) begin
                measuring <= 1'b1;
            end 
            // Only trigger when stop goes from 1 to 0 (Falling Edge)
            else if (stop == 0 && stop_prev == 1 && measuring == 1) begin
				measuring <= 1'b0;
				elapsed_count <= {8'h0,count};
			end
        end
    end
    
endmodule

