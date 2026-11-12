// bod_aux_wrapper.v
// brownout_wrapper + aux_reg
//

`timescale 1ns/1ps
`default_nettype none

module bod_aux_wrapper (
`ifdef USE_POWER_PINS
	inout wire VDD,
	inout wire VSS,
`endif
	// WB Signals
	input wire user_wb_clk,
	input wire user_wb_rst,
	input wire user_wb_stb,
	input wire user_wb_cyc,
	input wire user_wb_we,
	input wire [3:0] user_wb_sel,
	input wire [31:0] user_wb_adr,
	input wire [31:0] user_wb_dat_wr,
	output wire [31:0] aux_wb_dat_rd,
	output wire aux_wb_ack,

	// BOD Signals
	input wire por_raw_n,
	output wire bodpor_n
);
	wire [63:0] aux_reg_out;
	wire bod_enable = aux_reg_out[0]; // BOD_CTRL[0]

	// aux_reg
	aux_regs # (
		.BASE_ADDR (32'h3000_2000),
		.NUM_REGS (2),
		.RW_MASK  ({32'h0000_0000, 32'h0000_0001})
	) aux_bod (
		.wb_clk_i(user_wb_clk),
		.wb_rst_i(user_wb_rst),
		.wb_stb_i(user_wb_stb),
		.wb_cyc_i(user_wb_cyc),
		.wb_we_i(user_wb_we),
		.wb_sel_i(user_wb_sel),
		.wb_adr_i(user_wb_adr),
		.wb_dat_i(user_wb_dat_wr),
		.wb_dat_o(aux_wb_dat_rd),
		.wb_ack_o(aux_wb_ack),
		.ro_in(64'h0),
		.reg_out(aux_reg_out)
	);


	// brownout_wrapper
	brownout_wrapper bod_wrapper (
	`ifdef USE_POWER_PINS
		.VDD(VDD),
		.VSS(VSS),
	`endif
		.clk(user_wb_clk),
		.por_reset(por_raw_n),
		.enable(bod_enable),
		.bodpor_reset(bodpor_n)
	);

endmodule
`default_nettype wire
