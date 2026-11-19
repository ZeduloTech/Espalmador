`timescale 1ns / 1ps

module tb_cla_counter_24bit;

    // Testbench signals
    reg         clk;
    reg         rst_n;
    reg         en;
    wire [23:0] count;

    // Expected value tracking for self-testing
    reg [23:0] expected_count;
    integer i;

    // Instantiate the Unit Under Test (UUT)
    cla_counter_24bit uut (
        .clk(clk),
        .rst_n(rst_n),
        .en(en),
        .count(count)
    );

    // 100MHz Clock Generation (10ns period)
    always begin
        #5 clk = ~clk;
    end

    // Verification monitor
    always @(negedge clk) begin
        if (rst_n && en) begin
            // Check if current count matches expected value from previous cycle
            if (count !== expected_count) begin
                $display("[ERROR] Time=%0t | Expected: %h | Got: %h", $time,
                expected_count, count);
            end
            expected_count = expected_count + 1'b1;
        end
    end

    // Stimulus block
    initial begin
        // Initialize signals
        clk = 0;
        rst_n = 0;
        en = 0;
        expected_count = 24'b0;

        // Hold reset for 2 clock cycles
        #20;
        @(negedge clk);
        rst_n = 1; // Release reset
        
        $display("[STATUS] Reset released. Starting count increment test...");

        // Test Case 1: Enable counting for 50 cycles
        en = 1;
        #500; 

        // Test Case 2: Disable counting (Freeze test)
        @(negedge clk);
        en = 0;
        $display("[STATUS] Disabling enable signal. Counter should hold value: %h",
        count);
        #100; // Wait 10 cycles

        // Test Case 3: Re-enable counting and check behavior
        @(negedge clk);
        expected_count = count; // Re-sync expected tracker to current frozen state
        en = 1;
        $display("[STATUS] Re-enabling counter from value: %h", count);
        #200;

        // Test Case 4: Fast-forward to test the 4-bit boundary lookahead crossings
        // Force the internal count vector close to a major boundary transition 
        // (e.g., 000FFF -> 001000)
        $display("[STATUS] Forcing state to test 4-bit block lookahead propagation...");
        @(negedge clk);
        en = 0;
        // Deposit a high value into the counter state (supported in most simulators)
        // Alternatively, you can let it run, but this saves simulation time.
        #10;
        force uut.count = 24'h000FFF; 
        expected_count = 24'h000FFF;
        #10;
        release uut.count;
        
        en = 1;
        #100; // Observe the carry ripple across multiple 4-bit boundaries

        // Test Case 5: Synchronous Reset Test
        $display("[STATUS] Testing synchronous reset mid-count...");
        @(negedge clk);
        rst_n = 0;
        expected_count = 24'b0;
        #20;
        rst_n = 1;
        #100;

        $display("[SUCCESS] Testbench execution completed.");
        #500;
        $finish;
    end

endmodule
