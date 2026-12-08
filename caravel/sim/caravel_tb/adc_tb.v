`default_nettype none
/*
 * SAR ADC digital interface
 *
 * Flow:
 *   firmware checks reset values and pointer write, runs the ADC for
 *   >= 8 samples and reads them back, checks the buffer is read-only, then
 *   runs a wrap from slot 28 past the end and reads those back -> gpio = 1
 *
 * Checks in this testbench (RTL only):
 *   - fail monitor: firmware reports a failed step by writing its code
 *     to 0x30002004
 *   - Scoreboard: records the ADC output at every capture, at the slot it
 *     goes to, and checks every buffer value firmware reads over Wishbone
 *   - At the end: ADC stopped (XRST=0) and at least one buffer read checked
 *
 * In GL (hierarchy flattened) only the gpio pass/timeout is used.
 */

`timescale 1 ns / 1 ps

module adc_tb;
    reg clock;
    reg RSTB;
    reg power1;

    wire gpio;
    wire [37:0] mprj_io;
    wire flash_csb;
    wire flash_clk;
    wire flash_io0;
    wire flash_io1;
    wire flash_io2;
    wire flash_io3;
    wire uart_tx;

    reg test_success = 1'b0;

    assign uart_tx = mprj_io[6];

    always #10.42 clock <= (clock === 1'b0);    // 48 MHz
    initial clock = 0;

    `define CHIP_TOP_HIER uut.chip
    `include "sdf.vh"

    // Hierarchy shortcuts (RTL)
    `define CORE    `CHIP_TOP_HIER.i_chip_core
    `define ADCWB   `CORE.u_adc_wb

    // Timeout
    // 400k cycles @ 48 MHz = ~8.3 ms
    initial begin
        $display("ADC Test started");
        repeat (400) repeat (1000) @(posedge clock);
        $display("%c[1;31m", 27);
        `ifdef GL
            $display("Monitor: Timeout, Test ADC (GL) Failed");
        `else
            $display("Monitor: Timeout, Test ADC (RTL) Failed");
        `endif
        $display("%c[0m", 27);
        $finish;
    end

`ifndef GL
    // firmware fail monitor
    always @(posedge `CORE.user_wb_clk) begin
        if (`CORE.user_wb_stb && `CORE.user_wb_cyc && `CORE.user_wb_we &&
            `CORE.user_wb_adr == 32'h3000_2004) begin
            $display("%c[1;31mMonitor: Test ADC FAILED: firmware code 0x%0h (ptr=%0d)%c[0m",
                     27, `CORE.user_wb_dat_wr, `ADCWB.ptr, 27);
            $finish;
        end
    end

    // progress
    always @(`ADCWB.ctrl_xrst) $display("%t ADC: XRST=%b", $time, `ADCWB.ctrl_xrst);

    // buffer scoreboard
    // OUT holds for the whole conversion, so it is valid when adc_wb captures.
    // Buffer window 0x3000_2180..21FC: adr[31:7] = 0x3000_2180 >> 7, index = adr[6:2]
    reg [5:0]  exp_buf [0:31];
    reg [31:0] exp_valid = 32'h0;
    integer    n_checked = 0;
    integer    n_captured = 0;

    wire       buf_rd_ack = `ADCWB.wbs_ack_o && !`CORE.user_wb_we &&
                            (`CORE.user_wb_adr[31:7] == 25'h0600043);
    wire [4:0] buf_idx    = `CORE.user_wb_adr[6:2];

    always @(posedge `CORE.user_wb_clk) begin
        if (`ADCWB.capture) begin
            exp_buf[`ADCWB.ptr]   <= `CORE.adc_out;
            exp_valid[`ADCWB.ptr] <= 1'b1;
            n_captured = n_captured + 1;
        end

        if (buf_rd_ack) begin
            if (!exp_valid[buf_idx] ||
                `CORE.user_wb_dat_rd[5:0] !== exp_buf[buf_idx]) begin
                $display("%c[1;31mMonitor: Test ADC FAILED: BUF[%0d] read %0d, expected %0d (valid=%b)%c[0m",
                         27, buf_idx, `CORE.user_wb_dat_rd[5:0], exp_buf[buf_idx],
                         exp_valid[buf_idx], 27);
                $finish;
            end
            n_checked = n_checked + 1;
        end
    end
`endif

    // ADC TEST
    initial begin
        wait (gpio === 1'b1);
`ifndef GL
        if (`ADCWB.ctrl_xrst !== 1'b0) begin
            $display("%c[1;31mMonitor: Test ADC FAILED: ADC left running (XRST=1)%c[0m", 27, 27);
            $finish;
        end
        if (n_checked == 0) begin
            $display("%c[1;31mMonitor: Test ADC FAILED: no buffer reads checked%c[0m", 27, 27);
            $finish;
        end
        $display("ADC: firmware done, final ptr = %0d", `ADCWB.ptr);
        $display("ADC: %0d samples captured, %0d buffer reads checked against ADC output",
                 n_captured, n_checked);
        $display("Monitor: ADC Test (RTL) finished");
`else
        $display("Monitor: ADC Test (GL) finished");
`endif
        test_success <= 1'b1;
    end

    initial begin
        RSTB <= 1'b0;
        #1000;
        RSTB <= 1'b1;
    end

    initial begin
        power1 <= 1'b0;
        #2000;
        power1 <= 1'b1;
    end

    wire VDD5V0;
    wire VSS;
    assign VDD5V0 = power1;
    assign VSS = 1'b0;

    assign mprj_io[3] = 1'b1;  // Force CSB high
    assign mprj_io[0] = 1'b0;  // Disable debug mode

    caravel uut (
        `ifdef USE_POWER_PINS
        .VDD      (VDD5V0),
        .VSS      (VSS),
        `endif
        .clock    (clock),
        .gpio     (gpio),
        .mprj_io  (mprj_io),
        .flash_csb(flash_csb),
        .flash_clk(flash_clk),
        .flash_io0(flash_io0),
        .flash_io1(flash_io1),
        .flash_io2(flash_io2),
        .flash_io3(flash_io3),
        .resetb   (RSTB)
    );

    spiflash #(
        .FILENAME({`HEX_PREFIX, "adc.hex"})
    ) spiflash (
        .csb(flash_csb),
        .clk(flash_clk),
        .io0(flash_io0),
        .io1(flash_io1),
        .io2(flash_io2),
        .io3(flash_io3)
    );

endmodule
`default_nettype wire
