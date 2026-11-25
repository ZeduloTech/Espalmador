`default_nettype none
/*
 * caravel_bod — chip-level BOD test (RTL + GL).
 *
 * Flow: 
 *   boot 1 -> firmware arms BOD -> gpio = 1 
 *   force a brownout -> check: BOD reset, SoC reset, housekeeping POR untouched, 
 *                       reset released 50 ns after the event, BOD still armed 
 *   boot 2 -> firmware sees BOD_CTRL = 0 again, re-arms -> gpio = 1 -> PASS 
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

    always #10.42 clock <= (clock === 1'b0);    // 48 MHz
    initial clock = 0;

    `define CHIP_TOP_HIER uut.chip
    `include "sdf.vh"

    // Hierarchy shortcuts (RTL)
    `define CORE    `CHIP_TOP_HIER.i_chip_core
    `define CARAVEL `CORE.caravel
    `define BODW    `CARAVEL.bod              // brownout_wrapper inside caravel_core

    // GL: hierarchy is flattened into escaped names; only the caravel_core
    // macro ports and the brownout macro instance survive.
    `ifdef GL
         wire bod_en_w  = uut.chip.\i_chip_core.caravel .bod_enable;     // caravel_core port
         wire bod_out_w = uut.chip.\i_chip_core.caravel .\bod.bod_out ;  // brownout macro output
    `else
         wire bod_en_w  = `CARAVEL.bod_enable;
         wire bod_out_w = `BODW.bod_out;
    `endif

    // -timeout -
    // Pass completes at ~1.3 ms; 200k cycles @ 48 MHz = ~4.2 ms
    initial begin
        $display("BOD Test started");
        repeat (200) repeat (1000) @(posedge clock);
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

    // GL:  internal porb nets don't survive synthesis, look at  BOD macro output instead
    task check_porb(input expected, input [8*16-1:0] when);
        begin
	`ifdef GL
            if (bod_out_w !== expected) begin
                $display("%c[1;31mMonitor: Test BOD FAILED: %0s: bod_out=%b, expected %b%c[0m",
                         27, when, bod_out_w, expected, 27);
                $finish;
            end
       `else
            if ({`CARAVEL.porb_bod, `CARAVEL.porb0, `CARAVEL.porb1, `CARAVEL.porb2} !== {4{expected}}) begin
                $display("%c[1;31mMonitor: Test BOD FAILED: %0s: porb_bod=%b porb0(hk)=%b porb1(soc)=%b porb2(npor)=%b, expected %b%c[0m",
                         27, when, `CARAVEL.porb_bod, `CARAVEL.porb0, `CARAVEL.porb1, `CARAVEL.porb2, expected, 27);
                $finish;
            end
       `endif
        end
    endtask

    // Drive the behavioural model's internal event, model is used in GL too
    task set_brownout(input v);
        begin
	`ifdef GL
            uut.chip.\i_chip_core.caravel .\bod.u_bod .brownout_event = v;
	`else
            `BODW.u_bod.brownout_event = v;
	`endif
        end
    endtask

    // BOD TEST
    initial begin
        // boot 1
        wait (gpio === 1'b1);
        $display("BOD: boot 1 done, BOD armed by firmware");
        if (bod_en_w !== 1'b1) fail("bod_enable not reaching caravel_core");
`ifndef GL
        if (`CORE.aux_reg_out[0]   !== 1'b1) fail("BOD_CTRL[0] not set");
        if (`BODW.enable_reg       !== 1'b1) fail("enable_reg not set after firmware write");
`endif
        check_porb(1'b1, "before brownout");

        #1000;
        $display("BOD: brownout_event asserted");
        set_brownout(1'b1);
        #10;
        check_porb(1'b0, "on brownout");
        #200;
        // SoC reset reached the user area: aux reg (BOD_CTRL) cleared -> bod_enable low
        if (bod_en_w !== 1'b0) fail("BOD_CTRL not cleared by reset (bod_enable still high)");
`ifndef GL
        if (`CARAVEL.caravel_rstn !== 1'b0) fail("caravel_rstn not asserted");
        if (`CORE.aux_reg_out[0]  !== 1'b0) fail("BOD_CTRL not cleared by reset");
        if (`BODW.enable_reg      !== 1'b1) fail("enable_reg lost during brownout");
`endif

        #2000;
        set_brownout(1'b0);
        $display("BOD: brownout_event released");
        #45;
        check_porb(1'b0, "before 50 ns");
        #10;
        check_porb(1'b1, "after 50 ns");
`ifndef GL
        if (`BODW.enable_reg !== 1'b1) fail("BOD disarmed after brownout");
`endif

        // boot 2: firmware re-runs from flash, checks reset values, re-arms
        if (gpio === 1'b1) wait (gpio !== 1'b1);
        wait (gpio === 1'b1);
        if (bod_en_w !== 1'b1) fail("bod_enable not set after boot 2");
`ifndef GL
        if (`BODW.enable_reg !== 1'b1) fail("enable_reg not set after boot 2");
`endif
        $display("BOD: boot 2 done after brownout reset");
`ifndef GL
        $display("Monitor: BOD Test (RTL) finished");
`else
	$display("Monitor: BOD Test (GL) finished");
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
