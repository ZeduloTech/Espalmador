
//
// Copyright (c) 2026 Zedulo Sweden AB
// SPDX-License-Identifier: Apache-2.0
//
// ADC Digital interface
//
// Register map
//   +0x00  ADC_CTRL [0] XRST to ADC (0 = ADC held in reset), RW, reset 0
//   +0x04  ADC_PTR [AW-1:0] buffer pointer (next slot to write), RW, reset 0
//   +DEPTH*4 BUF[i] [5:0] conversion result i, RO (writes ignored, still ACKed)
//
// On each rising edge of EOC the ADC result is stored at BUF[ptr] and ptr is incremmeted.
// DEPTH is a power of 2, so ptr wraps by itself (circular buffer).
//

`default_nettype none
module adc_wb #(
	parameter [31:0] BASE = 32'h3000_2100,
	parameter DEPTH = 32
) (
	//WB
	input wb_clk_i,
	input wb_rst_i,	

	input wbs_stb_i,
	input wbs_cyc_i,
	input wbs_we_i,
	input [3:0] wbs_sel_i,
	input [31:0] wbs_adr_i,
	input [31:0] wbs_dat_i,
	output reg wbs_ack_o,
	output reg [31:0]  wbs_dat_o,

	//ADC
	output adc_xrst,
	input [5:0] adc_out,
	input adc_eoc
);
	localparam AW = $clog2(DEPTH); // pointer width
	localparam WINBITS = AW + 3; // window = DEPTH*8 bytes

	// Address decode
	wire hit = (wbs_adr_i[31:WINBITS] == BASE[31:WINBITS]);
	wire is_buf = wbs_adr_i[AW+2]; //upper half of window
	wire [AW-1:0] idx = wbs_adr_i[AW+1:2]; //word index in half
	wire is_ctrl = ~is_buf & (idx == 0);
	wire is_ptr = ~is_buf & (idx == 1);
 
	wire req = wbs_stb_i & wbs_cyc_i & hit & ~wbs_ack_o;
	wire wr_ctrl = req & wbs_we_i & is_ctrl & wbs_sel_i[0];
	wire wr_ptr = req & wbs_we_i & is_ptr & wbs_sel_i[0];

	// regs
	reg ctrl_xrst;
	reg [AW-1:0] ptr;
	reg [5:0] out_r;
	reg eoc_r, eoc_q;

	assign adc_xrst = ctrl_xrst;
	wire capture = eoc_r & ~eoc_q;

	// EOC Edge detect
	/*
	* since adc MACRO does not have liberty files,
	* STA cannot times its output
	* EOC is first registered (eoc_r) to keep that path to a single flop
	* eoc_q holds the previous value, so 'capture' is high for exactly
	* one clok when EOC rises. EOC is 1 clock pulse
	*
	*/
	always @(posedge wb_clk_i) begin
		if (wb_rst_i) begin
			eoc_r <= 1'b0;
			eoc_q <= 1'b0;
		end else begin
			eoc_r <= adc_eoc;
			eoc_q <= eoc_r;
		end
	end

	// Control registers
	/*
	* ctrl_xrst drives the ADC reset directly: 0 after WB reset
	* ADC stays stopped until firmware writes 1  to ADC_CTL
	* ptr is the next buffer slot to fill; it increments on every capture
	* and wraps itself (DEPTH power if 2)
	* Firmware write to the same cycle as a capture wins, so written
	* value never lost
	*
	*/
	always @(posedge wb_clk_i) begin
		if (wb_rst_i) begin
			ctrl_xrst <= 1'b0;
			ptr <= {AW{1'b0}};
		end else begin
			if (wr_ctrl)
				ctrl_xrst <= wbs_dat_i[0];

			if (wr_ptr)
				ptr <= wbs_dat_i[AW-1:0];
			else if (capture)
				ptr <= ptr + 1'b1;
		end
	end

	// result buffer
	/*
	* out_r registers OUT for the same timin reason as eoc_r.
	* OUT Is stable from 1 clock before EOC to ~5 clock after. extra delay safe
	* on capture the sample goes into buffer[ptr] (same cyc as ptr increment
	* reset-less to conserve space
	*
	*/
	reg [5:0] buffer [0:DEPTH-1];

	always @(posedge wb_clk_i) begin
		out_r <= adc_out;
		if (capture)
			buffer[ptr] <= out_r;
	end

	// Wishbone ack and read data
	/*
	* One register ACK per access (req gated by ~ack, no double ack)
	* very address acked including the read-only buffer, so bus never stalls
	* wbs_dat_o is 0 except during an ack (chip_core ORs) reads data on bus
	*
	*/
	always @(posedge wb_clk_i) begin
		if (wb_rst_i) begin
			wbs_ack_o <= 1'b0;
			wbs_dat_o <= 32'h0;
		end else begin
			wbs_ack_o <= req;
			wbs_dat_o <= 32'h0;
			if (req & ~wbs_we_i) begin
				if (is_buf)
					wbs_dat_o <= {26'b0, buffer[idx]};
				else if (is_ctrl)
					wbs_dat_o <= {31'b0, ctrl_xrst};
				else if (is_ptr)
					wbs_dat_o <= {{(32-AW){1'b0}}, ptr};
			end
		end
	end

endmodule
`default_nettype wire
