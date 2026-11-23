// Behavioural sim models for the psTDC hard macros (RTL sim only).

`timescale 1ns/1ps

`ifdef SIM

module psTDC_model #(
    parameter real RES_PS   = 30.0,
    parameter      B_RISING = 1
) (
    input             A, B, rst_n, ext_pulse_n,
    output reg [12:0] q
);
    reg      s_tog = 1'b0, c_tog = 1'b0;   // set/clear toggles (one driver each)
    reg      done  = 1'b0;
    realtime t0;
    wire     glue_n  = (s_tog == c_tog);       // low while a glue pulse is active
    wire     pulse_n = glue_n & ext_pulse_n;
    wire     b_edge  = B_RISING ? B : ~B;

    // glue: starts on A falling ...
    always @(negedge A or negedge rst_n)
        if (!rst_n)                s_tog <= 1'b0;
        else if (!done && glue_n)  s_tog <= ~s_tog;
    // ... ends on the next selected B edge
    always @(posedge b_edge or negedge rst_n)
        if (!rst_n)                c_tog <= 1'b0;
        else if (!glue_n)          c_tog <= ~c_tog;

    // measure the low width of the (combined) pulse
    always @(negedge pulse_n) if (rst_n && !done) t0 = $realtime;
    always @(posedge pulse_n or negedge rst_n) begin
        if (!rst_n) begin
            q <= 13'd0; done <= 1'b0;
        end else if (!done) begin
            q    <= ((($realtime - t0) * 1000.0 / RES_PS) >= 8191.0) ? 13'h1FFF
                    : $rtoi(($realtime - t0) * 1000.0 / RES_PS);
            done <= 1'b1;
        end
    end
    initial q = 13'd0;
endmodule

module compensated_psTDC (
`ifdef USE_POWER_PINS
    inout VDD, inout VSS,
`endif
    input  A, B, RESET,
    output Q0, Q1, Q2, Q3, Q4, Q5, Q6, Q7, Q8, Q9, Q10, Q11, Q12
);
    wire [12:0] q;
    psTDC_model #(.RES_PS(22.7), .B_RISING(1)) m (
        .A(A), .B(B), .rst_n(RESET), .ext_pulse_n(1'b1), .q(q));
    assign {Q12,Q11,Q10,Q9,Q8,Q7,Q6,Q5,Q4,Q3,Q2,Q1,Q0} = q;
endmodule

module uncompensated_psTDC (
`ifdef USE_POWER_PINS
    inout VDD, inout VSS,
`endif
    input  A, B, RESET, ext_pulse,
    output Q0, Q1, Q2, Q3, Q4, Q5, Q6, Q7, Q8, Q9, Q10, Q11, Q12
);
    wire [12:0] q;
    psTDC_model #(.RES_PS(32.5), .B_RISING(1)) m (
        .A(A), .B(B), .rst_n(RESET), .ext_pulse_n(ext_pulse), .q(q));
    assign {Q12,Q11,Q10,Q9,Q8,Q7,Q6,Q5,Q4,Q3,Q2,Q1,Q0} = q;
endmodule

module shrinking_tdc (
`ifdef USE_POWER_PINS
    inout VDD, inout VSS,
`endif
    input         A, B, rst_n,
    output [12:0] count
);
    psTDC_model #(.RES_PS(28.0), .B_RISING(0)) m (
        .A(A), .B(B), .rst_n(rst_n), .ext_pulse_n(1'b1), .q(count));
endmodule

`endif
