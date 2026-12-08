// aux_regs.v
//

`timescale 1ns/1ps
`default_nettype none

module aux_regs #(
	parameter [31:0]  BASE_ADDR = 32'h3000_2000,
	parameter	  NUM_REGS = 2,
	parameter [NUM_REGS*32-1:0] RW_MASK = {32'h0000_0000, // 0X04, ADC
					       32'h0000_0001} //0X00, BOD
) (
	input wire wb_clk_i,
	input wire wb_rst_i,
	input wire wb_stb_i,
	input wire wb_cyc_i,
	input wire wb_we_i,
	input wire [3:0] wb_sel_i,
	input wire [31:0] wb_adr_i,
	input wire [31:0] wb_dat_i,
	output wire [31:0] wb_dat_o,
	output reg wb_ack_o,

	input wire [NUM_REGS*32-1:0] ro_in, // read only inputs, ADC
	output wire [NUM_REGS*32-1:0] reg_out // RW register contents to dev
);

	// 4 KB window decode
	//wire hit= (wb_adr_i[31:12] == BASE_ADDR[31:12]);
	wire hit=(wb_adr_i[31:8] == BASE_ADDR[31:8]); // double ack on ADC prevented
	wire req= wb_stb_i & wb_cyc_i & hit & ~wb_ack_o;
	wire [9:0] idx = wb_adr_i[11:2];

	// Byte lane write msk
	wire [31:0] be = {{8{wb_sel_i[3]}}, {8{wb_sel_i[2]}},
			 {8{wb_sel_i[1]}}, {8{wb_sel_i[0]}}};

	reg [31:0] regs [0:NUM_REGS-1];
	reg [31:0] rdata;

	// Reset & Write branch
	integer index;
	always @(posedge wb_clk_i or posedge wb_rst_i) begin
		if (wb_rst_i) begin
			for (index = 0; index < NUM_REGS; index = index + 1)
				regs[index] <= 32'h0;
		end else if (req && wb_we_i) begin
			for (index = 0; index < NUM_REGS; index = index + 1)
				if (idx == index)
					regs[index] <= ((regs[index] & ~be) | (wb_dat_i & be)) & RW_MASK[index*32 +: 32];
		end
	end

	// One registered ACK per access
	always @(posedge wb_clk_i or posedge wb_rst_i) begin
		if (wb_rst_i) wb_ack_o <= 1'b0;
		else wb_ack_o <= req;
	end

	// Read data: RW bits from regs, the rest from ro_in; 0 outside the defined regs
	always @(*) begin
		rdata = 32'h0;
		for (index = 0; index < NUM_REGS; index = index + 1)
			if (idx == index)
				rdata = (regs[index] & RW_MASK[index*32 +: 32]) |
					(ro_in[index*32 +: 32] & ~RW_MASK[index*32 +: 32]);
	end

	assign wb_dat_o = wb_ack_o ? rdata : 32'h0;

	// Outputs
	genvar g;
	generate
		for (g = 0; g < NUM_REGS; g = g + 1) begin
			assign reg_out[g*32 +: 32] = regs[g] & RW_MASK[g*32 +:32];
		end
	endgenerate

endmodule
`default_nettype wire
