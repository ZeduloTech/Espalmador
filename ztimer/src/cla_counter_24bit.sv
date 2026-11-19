// 4-Bit Carry-Look-ahead Incrementer Block
module cla_inc_4bit (
    input  [3:0] din,
    input        cin,
    output [3:0] dout,
    output       cout
);
    wire [3:0] c;

    // Carry-look-ahead logic for an incrementer (where Propagate P_i = din[i])
    assign c[0] = cin;
    assign c[1] = din[0] & c[0];
    assign c[2] = din[1] & c[1];
    assign c[3] = din[2] & c[2];
    
    // Group carry-out
    assign cout = din[3] & c[3];

    // Compute conditional outputs
    assign dout[0] = din[0] ^ c[0];
    assign dout[1] = din[1] ^ c[1];
    assign dout[2] = din[2] ^ c[2];
    assign dout[3] = din[3] ^ c[3];

endmodule

// 24-Bit Carry-Look-ahead Counter Top Module
module cla_counter_24bit (
    input             clk,
    input             rst_n, // Active-low synchronous reset
	input        	  clear, // Active-high clear signal from SPI
    input             en,    // Count enable
    output reg [23:0] count
);

    wire [23:0] next_count;
    wire [5:0]  carry;

    // Instantiate six 4-bit carry-look-ahead incrementers
    cla_inc_4bit block0 ( 
        .din(count[3:0]),   
        .cin(en),       
        .dout(next_count[3:0]),   
        .cout(carry[0]) 
        );
    cla_inc_4bit block1 ( 
        .din(count[7:4]),   
        .cin(carry[0]), 
        .dout(next_count[7:4]),   
        .cout(carry[1]) 
        );
    cla_inc_4bit block2 ( 
        .din(count[11:8]),  
        .cin(carry[1]), 
        .dout(next_count[11:8]),  
        .cout(carry[2]) 
        );
    cla_inc_4bit block3 ( 
        .din(count[15:12]), 
        .cin(carry[2]), 
        .dout(next_count[15:12]), 
        .cout(carry[3]) 
        );
    cla_inc_4bit block4 ( 
        .din(count[19:16]), 
        .cin(carry[3]), 
        .dout(next_count[19:16]), 
        .cout(carry[4]) 
        );
    cla_inc_4bit block5 ( 
        .din(count[23:20]), 
        .cin(carry[4]), 
        .dout(next_count[23:20]), 
        .cout(carry[5]) 
        );

    // Sequential state updates on the clock edge
    always @(posedge clk) begin
        if (!rst_n || clear == 1) begin
		      count <= 24'b0;
        end else begin
            count <= next_count;
        end
    end

endmodule
