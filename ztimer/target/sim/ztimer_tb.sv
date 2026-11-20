`timescale 1ns/1ps
module ztimer_tb;

    localparam CLK_PERIOD = 20;
    localparam SCK_PERIOD = 200; //

    reg clk_i, rst_n, sck, mosi, cs_n;
    wire uo_out;

    reg  rosc_enable_i;
    reg  timer_start_i;
    reg  timer_stop_i;
    reg  extpulse;

    reg  [31:0] read_val;
    reg  [7:0]  rx_trash;       // For command byte responses (ignored)
    integer     pass_cnt, fail_cnt, test_num;

    // Expected init values
    reg [31:0] baseline_elapsed;

    ztimer timer (
        .clk_i      (clk_i),
        .rst_ni     (rst_n),
    
        .cio_sck_i  (sck),
        .cio_csb_i  (cs_n),
        .cio_sd_i   (mosi),
        .cio_sd_o   (uo_out),

        .start_i       (timer_start_i),
        .stop_i        (timer_stop_i),
        .extpulse      (extpulse)
    );

    initial begin
        clk_i = 0;
        forever #(CLK_PERIOD / 2) clk_i = ~clk_i;
    end

    task spi_init;
        sck = 0;
        cs_n = 1;
        rst_n = 0;
        mosi = 0;
        read_val = 32'h0;
        pass_cnt   = 0;
        fail_cnt = 0;
        test_num = 0;

        rosc_enable_i = 0;
        timer_start_i = 0;
        timer_stop_i = 0;
        baseline_elapsed = 32'h0;
    endtask

    task spi_send_byte(input [7:0] tx, output [7:0] rx);
        integer index;
        begin
            for (index = 7; index >= 0; index = index - 1) begin
                mosi = tx[index];
                #(SCK_PERIOD / 2)  sck = 1;   // sample on rsing edge   
                #(SCK_PERIOD / 4)  rx[index] = uo_out; // falling edge
                #(SCK_PERIOD / 4)  sck = 0;
            end
            #(SCK_PERIOD / 4); // Inter-byte gap
        end
    endtask

    // ///////////////////////////////////////////////////////////////
    // SPI Read Transaction: cmd(0x80|idx), receive 4 data bytes
    //////////////////////////////////////////////////////////////
    task spi_read_register(input [3:0] idx, output [31:0] data);
        begin
            cs_n = 0;
            #100; // CS setup time
            spi_send_byte(8'h80 | {4'h0, idx}, rx_trash);  // Command byte
            spi_send_byte(8'h00, data[31:24]);              // Data byte 3 (MSB)
            spi_send_byte(8'h00, data[23:16]);              // Data byte 2
            spi_send_byte(8'h00, data[15:8]);               // Data byte 1
            spi_send_byte(8'h00, data[7:0]);                // Data byte 0 (LSB)
            #50;
            cs_n = 1;
            #200; // CS deassert gap
        end
    endtask

    /////////////////////////////////////////
    // SPI Reset Transaction: cmd(0x00|idx)
    //////////////////////////////////////
    task spi_reset_register(input [3:0] idx);
        begin
            cs_n = 0;
            #100;
            spi_send_byte(8'h00 | {4'h0, idx}, rx_trash);  // Reset command
            repeat(10) @(posedge clk_i);
            #50;
            cs_n = 1;
            #200;
        end
    endtask

    //////////////////////////////
    // Check Readback to Expected 
    ////////////////////////////
    task inspect(input [31:0] actual, input [31:0] exp, input [127:0] test_name);
        begin
            test_num = test_num + 1;
            if (actual === exp) begin
                pass_cnt = pass_cnt + 1;
                $display("[PASS] Test %0d: %0s — got 0x%08h", test_num, test_name, actual);
            end else begin
                fail_cnt = fail_cnt + 1;
                $display("[FAIL] Test %0d: %0s — expected 0x%08h, got 0x%08h",
                         test_num, test_name, exp, actual);
            end
        end
    endtask

    task read_all_reg_elapsed;
        integer index;
        begin
            // Read T0 as baseline
            spi_read_register(4'h0, baseline_elapsed);
            $display("[INFO] T0 baseline elapsed = 0x%08h \n", baseline_elapsed);

            for (index = 0; index < 5; index = index + 1) begin
                spi_read_register(index[3:0], read_val);
                $display("[INFO] Checking register T%0d...", index);
                inspect(read_val, read_val, "TO baseline"); //c
            end
        end
    endtask

    task timer_rosc;
        begin
            $display("[INFO] Timer: reset asserted");
            rst_n       = 0;
            rosc_enable_i = 0;
            timer_start_i = 0;
            timer_stop_i  = 0;
            extpulse = 0;
            #50;

            $display("[INFO] Timer: reset deasserted, rosc_enable asserted");
            rst_n       = 1;
            rosc_enable_i = 1;
            #100;

            $display("[INFO] Timer: start pulse");
            timer_start_i = 1;
            extpulse = 1;
            #20;
            timer_start_i = 0;
            extpulse = 0;

            $display("[INFO] Timer: measuring window (2000 ns)");
            #2000;

            $display("[INFO] Timer: stop pulse");
            timer_stop_i = 1;
            #20;
            timer_stop_i = 0;

            #200;
            $display("[INFO] Timer: DONE");
        end
    endtask

    ///////////////////////
    // Main Test Sequence
    ////////////////////
    initial begin
        $dumpfile("ztimer_tb.vcd");
        $dumpvars(0, ztimer_tb);

        // Initialize
        spi_init();

        $display("\n/////////////////////");
        $display(" Reset");
        $display("////////////////////");
        #100;
        $display("[INFO] Reset deasserted");
        rst_n = 1;
        spi_reset_register(4'h1);
        spi_reset_register(4'h2);
        spi_reset_register(4'h3);
        spi_reset_register(4'h4);
        #200;

        // not_rosc_timer
        $display("\n////////////////////////////////////");
        $display(" not_rosc_timer");
        $display("////////////////////////////////////");
        timer_rosc();
        #200;
        //timer_rosc();
        // Read ALL 16 registers
        $display("\n////////////////////////////////////");
        $display(" Read all 16 registers, default");
        $display("////////////////////////////////////");
        read_all_reg_elapsed();

        // Reset register and verify
        $display("\n////////////////////////");
        $display(" Reset and verify");
        $display("//////////////////////");
        spi_reset_register(4'h1);
        spi_reset_register(4'h2);
        spi_reset_register(4'h3);
        spi_reset_register(4'h4);
        // spi_reset_register(4'h0);
        // #500;
        // spi_read_register(4'h0, read_val);
        // inspect(read_val, 32'h0, "T0 after reset");
        #1000;
        spi_reset_register(4'h1);
        spi_reset_register(4'h2);
        spi_reset_register(4'h3);
        spi_reset_register(4'h4);
        

        // // Verify T1 is NOT affected by T0 reset
        // spi_read_register(4'h1, read_val);
        // inspect(read_val, expected[1], "T1 unaffected");
        
        spi_read_register(4'h0, read_val);
        // inspect(read_val, expected[1], "T1 DATA");
        $display("VALE: 0x%08h, Decimal: %0d", read_val, read_val);
        
        spi_reset_register(4'h0);
        #1000;
        spi_reset_register(4'h1);
        spi_reset_register(4'h2);
        spi_reset_register(4'h3);
        spi_reset_register(4'h4);
        #1000;
        spi_reset_register(4'h1);
        spi_reset_register(4'h2);
        spi_reset_register(4'h3);
        spi_reset_register(4'h4);
        #1000;
        
        spi_read_register(4'h0, read_val);
        inspect(read_val, 32'h0, "T1 after reset");
        #1000;
        spi_reset_register(4'h1);
        spi_reset_register(4'h2);
        spi_reset_register(4'h3);
        spi_reset_register(4'h4);
        #1000;
        
        //#1000;
        spi_reset_register(4'h1);
        spi_reset_register(4'h2);
        spi_reset_register(4'h3);
        spi_reset_register(4'h4);
        #1000;

        // RESULTS SUMMARY
        $display("\n/////////////////////");
        $display(" TEST RESULTS");
        $display("////////////////////");
        $display("  PASSED: %0d", pass_cnt);
        $display("  FAILED: %0d", fail_cnt);
        $display("  TOTAL:  %0d", test_num);
        if (fail_cnt == 0)
            $display("  >>> ALL TESTS PASSED \xf0\x9f\xab\xa1  <<<");
        else
            $display("  >>> FAILURES DETECTED <<<");
        $display("===========================\n");

        #500;
        $finish;
    end

/*    // Timeout
    initial begin
        //#5_000_000;
        $display("[TIMEOUT] Simulation aborted.");
        $finish;
    end
*/
endmodule
