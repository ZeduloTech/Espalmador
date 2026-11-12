`default_nettype none
/*
 * Flow:
 *   boot 1 -> firmware arms BOD -> gpio = 1
 *   force a brownout -> check: BOD reset, SoC reset, housekeeping POR untouched,
 *                       reset released 50 ns after the event, BOD still armed
 *   boot 2 -> firmware sees BOD_CTRL = 0 again, re-arms -> gpio = 1 -> PASS
 */
`timescale 1 ns / 1 ps

module bod_tb;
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

    always #10.42 clock <= (clock === 1'b0);
    initial clock = 0;

    `define CHIP_TOP_HIER uut.chip
    `include "sdf.vh"

    // Hierarchy shortcuts (RTL)
    `define CORE    `CHIP_TOP_HIER.i_chip_core
    `define BODW    `CORE.u_bod.bod_wrapper
    `define CARAVEL `CORE.caravel

    // BOD timeout
    initial begin
        $display("BOD Test started");
        repeat (900) repeat (1000) @(posedge clock);
        $display("%c[1;31m", 27);
        $display("Monitor: Timeout, Test BOD (RTL) Failed");
        $display("%c[0m", 27);
        $finish;
    end

    task fail(input [8*64-1:0] msg);
        begin
            $display("%c[1;31mMonitor: Test BOD FAILED: %0s%c[0m", 27, msg, 27);
            $finish;
        end
    endtask

    // BOD TEST 
    time t_off;
    initial begin
        // boot 1
        wait (gpio === 1'b1);
        $display("BOD: boot 1 done, BOD armed by firmware");
        if (`BODW.enable_reg !== 1'b1) fail("enable_reg not set after firmware write");
        if (`CORE.u_bod.aux_reg_out[0] !== 1'b1) fail("BOD_CTRL[0] not set");

        #1000;
        $display("BOD: brownout_event asserted");
        `BODW.u_bod.brownout_event = 1'b1;
        #10;
        if (`CORE.bodpor_n      !== 1'b0) fail("bodpor_n not asserted");
        if (`CARAVEL.porb1      !== 1'b0) fail("porb1 (SoC reset) not asserted");
        if (`CARAVEL.porb0      !== 1'b1) fail("porb0 (housekeeping) disturbed by brownout");
        #200;
        if (`CARAVEL.caravel_rstn !== 1'b0) fail("caravel_rstn not asserted");
        if (`CORE.u_bod.aux_reg_out[0]  !== 1'b0) fail("BOD_CTRL not cleared by reset");
        if (`BODW.enable_reg      !== 1'b1) fail("enable_reg lost during brownout");

        #2000;
        `BODW.u_bod.brownout_event = 1'b0;
        t_off = $time;
        $display("BOD: brownout_event released");
        #45;
        if (`CORE.bodpor_n !== 1'b0) fail("reset released before 50 ns");
        #10;
        if (`CORE.bodpor_n !== 1'b1) fail("reset not released after 50 ns");
        if (`CARAVEL.porb0 !== 1'b1) fail("porb0 disturbed");
        if (`BODW.enable_reg !== 1'b1) fail("BOD disarmed after brownout");

        // boot 2: firmware re-runs from flash, checks reset values, re-arms
        if (gpio === 1'b1) wait (gpio !== 1'b1);
        wait (gpio === 1'b1);
        if (`BODW.enable_reg !== 1'b1) fail("enable_reg not set after boot 2");
        $display("BOD: boot 2 done after brownout reset");
        $display("BOD Test (RTL) finished");
        test_success <= 1'b1;
    end

// DEBUG

// DEBUG END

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
        .FILENAME({`HEX_PREFIX, "bod.hex"})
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
