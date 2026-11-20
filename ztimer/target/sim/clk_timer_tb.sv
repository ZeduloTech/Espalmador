`timescale 1ns/1ps

module clk_timer_tb;
	
	reg clk_i;
	reg rst_n;					// Async active-low reset
	reg clear;					// Async active-high clear
	reg start;
	reg stop;
	//wire [31:0] debug_count;
	wire [31:0] elapsed_count;	

	// clk_timer instance
	clk_timer dut (
	    .clk_i(clk_i),
		.rst_n(rst_n),
		.clear(clear),
		.start(start),
		.stop(stop),
		//.debug_count(debug_count),
		.elapsed_count(elapsed_count)
	);
	
	initial begin
	    clk_i = 0;
	    forever #10 clk_i = ~clk_i;
    end


	initial begin
		$display("[STATUS] Normal operation mode");
		rst_n = 0;
		start = 1;
		stop  = 1;
		clear = 0;
		
		
		#50;
		rst_n = 1;
        
		#100;
		start = 0;
		#20;
		start = 1;
		$display("[STATUS] Reset released. Start triggered...");

		#2000;
		stop = 0;
		#20;
		stop = 1;
		#200;
		clear = 1;
		
		
		$display("[STATUS] Short pulse: 1ns");
		#50;
		rst_n = 0;
		clear = 0;
		
		#100;
		rst_n = 1;
		
		#90;
		start = 0;
		#1;
		start = 1;
		

		#500;
		stop = 0;
		#2;
		stop = 1;
		#200;
		
		
		$display("[STATUS] Long pulse: 100ns");
		#50;
		rst_n = 0;
		clear = 1;
		
		#100;
		rst_n = 1;
		clear = 0;
		
		#100;
		start = 0;
		#100;
		start = 1;
		

		#2000;
		stop = 0;
		#100;
		stop = 1;
		#200;
		
		
		$display("[STATUS] Not asserting clear");
		#100;
		clear = 0;
		
		#100;
		start = 0;
		#100;
		start = 1;
		

		#1000;
		stop = 0;
		#100;
		stop = 1;
		#200;
		
		
		$display("[STATUS] Abnormal condition: start = 1, stop 1");
		#50;
		rst_n = 1;
		clear = 1;
		
		#100;
		clear = 0;
		
		#100;
		start = 0;	stop = 0;
		#100;
		start = 1;	stop = 1;
		#100;
		
		
		$display("[STATUS] Cross-checking clear");

		#100;
		start = 0;
		#100;
		start = 1;
		

		#2000;
		stop = 0;
		#100;
		stop = 1;
		#200;
		
		
		#50;
		clear = 1;
		#50;
		clear = 0;

		#2000;
		
	end

	initial begin
		$dumpfile("waveform.vcd");
		$dumpvars(0, clk_timer_tb);
		$monitor("T=%0t  elapsed_count=%0d", $time, elapsed_count);
		#15000 $finish;
	end

endmodule



