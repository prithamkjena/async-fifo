//============================================================================
// Testbench : async_fifo_tb
// Description : Comprehensive testbench for the asynchronous FIFO.
//               Exercises reset, basic write/read, full/empty flags,
//               simultaneous read/write, and data-integrity checks
//               with mismatched clock frequencies.
//============================================================================

`timescale 1ns / 1ps

module async_fifo_tb;

    //------------------------------------------------------------------------
    // Parameters
    //------------------------------------------------------------------------
    parameter DATA_WIDTH    = 8;
    parameter ADDR_WIDTH    = 4;
    parameter FIFO_DEPTH    = 1 << ADDR_WIDTH;  // 16

    parameter WCLK_PERIOD   = 10;   // 100 MHz write clock
    parameter RCLK_PERIOD   = 14;   //  ~71 MHz read clock (intentionally different)

    //------------------------------------------------------------------------
    // DUT signals
    //------------------------------------------------------------------------
    reg                    wclk;
    reg                    rclk;
    reg                    wrst_n;
    reg                    rrst_n;
    reg                    winc;
    reg                    rinc;
    reg  [DATA_WIDTH-1:0]  wdata;
    wire [DATA_WIDTH-1:0]  rdata;
    wire                   wfull;
    wire                   rempty;

    //------------------------------------------------------------------------
    // Scoreboard
    //------------------------------------------------------------------------
    reg [DATA_WIDTH-1:0] expected_queue [0:FIFO_DEPTH*4-1];
    integer              q_head = 0;
    integer              q_tail = 0;
    integer              error_count = 0;
    integer              read_count  = 0;
    integer              write_count = 0;

    //------------------------------------------------------------------------
    // Clock generation
    //------------------------------------------------------------------------
    initial wclk = 1'b0;
    always #(WCLK_PERIOD/2) wclk = ~wclk;

    initial rclk = 1'b0;
    always #(RCLK_PERIOD/2) rclk = ~rclk;

    //------------------------------------------------------------------------
    // DUT instantiation
    //------------------------------------------------------------------------
    async_fifo #(
        .DATA_WIDTH (DATA_WIDTH),
        .ADDR_WIDTH (ADDR_WIDTH)
    ) dut (
        .wclk   (wclk),
        .wrst_n (wrst_n),
        .winc   (winc),
        .wdata  (wdata),
        .wfull  (wfull),
        .rclk   (rclk),
        .rrst_n (rrst_n),
        .rinc   (rinc),
        .rdata  (rdata),
        .rempty (rempty)
    );

    //------------------------------------------------------------------------
    // Tasks
    //------------------------------------------------------------------------

    // Write a single word (waits for rising wclk edge)
    task write_word;
        input [DATA_WIDTH-1:0] data;
        begin
            @(posedge wclk);
            if (!wfull) begin
                winc  <= 1'b1;
                wdata <= data;
                expected_queue[q_tail] = data;
                q_tail = q_tail + 1;
                write_count = write_count + 1;
                @(posedge wclk);
                winc <= 1'b0;
            end else begin
                $display("[%0t] WARNING: Write attempted while FIFO full, data=0x%0h", $time, data);
            end
        end
    endtask

    // Read a single word and check against scoreboard
    task read_word;
        begin
            @(posedge rclk);
            if (!rempty) begin
                rinc <= 1'b1;
                @(posedge rclk);
                rinc <= 1'b0;
                // Allow a small settle time for combinational read
                #1;
                if (rdata !== expected_queue[q_head]) begin
                    $display("[%0t] ERROR: Read data mismatch! Got=0x%0h, Expected=0x%0h",
                             $time, rdata, expected_queue[q_head]);
                    error_count = error_count + 1;
                end else begin
                    $display("[%0t] OK: Read data=0x%0h matches expected", $time, rdata);
                end
                q_head = q_head + 1;
                read_count = read_count + 1;
            end else begin
                $display("[%0t] WARNING: Read attempted while FIFO empty", $time);
            end
        end
    endtask

    //------------------------------------------------------------------------
    // Main stimulus
    //------------------------------------------------------------------------
    integer i;

    initial begin
        // Optional: generate VCD waveform dump
        $dumpfile("async_fifo_tb.vcd");
        $dumpvars(0, async_fifo_tb);

        // ---- Initialization ----
        winc   = 1'b0;
        rinc   = 1'b0;
        wdata  = {DATA_WIDTH{1'b0}};
        wrst_n = 1'b0;
        rrst_n = 1'b0;

        // Hold reset for a few cycles
        #(WCLK_PERIOD * 5);
        wrst_n = 1'b1;
        rrst_n = 1'b1;
        #(WCLK_PERIOD * 3);

        // ================================================================
        // TEST 1: Verify empty after reset
        // ================================================================
        $display("\n===== TEST 1: Empty flag after reset =====");
        if (rempty !== 1'b1)
            $display("[FAIL] FIFO not empty after reset");
        else
            $display("[PASS] FIFO is empty after reset");

        if (wfull !== 1'b0)
            $display("[FAIL] FIFO full flag asserted after reset");
        else
            $display("[PASS] FIFO full flag de-asserted after reset");

        // ================================================================
        // TEST 2: Basic write then read
        // ================================================================
        $display("\n===== TEST 2: Basic write & read =====");
        for (i = 0; i < 5; i = i + 1) begin
            write_word(i[DATA_WIDTH-1:0] + 8'hA0);
        end

        // Wait for synchronizers to propagate
        #(RCLK_PERIOD * 4);

        for (i = 0; i < 5; i = i + 1) begin
            read_word;
        end

        // Wait for synchronizers
        #(WCLK_PERIOD * 4);

        // ================================================================
        // TEST 3: Fill FIFO to full
        // ================================================================
        $display("\n===== TEST 3: Fill FIFO to full =====");
        for (i = 0; i < FIFO_DEPTH; i = i + 1) begin
            write_word(i[DATA_WIDTH-1:0]);
        end

        // Wait for full flag to propagate
        #(WCLK_PERIOD * 4);

        if (wfull !== 1'b1)
            $display("[FAIL] FIFO not full after writing %0d entries", FIFO_DEPTH);
        else
            $display("[PASS] FIFO full flag asserted after %0d writes", FIFO_DEPTH);

        // ================================================================
        // TEST 4: Drain FIFO completely
        // ================================================================
        $display("\n===== TEST 4: Drain FIFO to empty =====");
        // Wait for data to be visible in read domain
        #(RCLK_PERIOD * 4);

        for (i = 0; i < FIFO_DEPTH; i = i + 1) begin
            read_word;
        end

        // Wait for empty flag
        #(RCLK_PERIOD * 4);

        if (rempty !== 1'b1)
            $display("[FAIL] FIFO not empty after reading all entries");
        else
            $display("[PASS] FIFO empty after draining all entries");

        // ================================================================
        // TEST 5: Simultaneous read & write (interleaved)
        // ================================================================
        $display("\n===== TEST 5: Simultaneous read and write =====");

        // Pre-fill a few entries
        for (i = 0; i < 4; i = i + 1) begin
            write_word(8'hC0 + i[DATA_WIDTH-1:0]);
        end
        #(RCLK_PERIOD * 4);

        // Now write and read concurrently using fork-join
        fork
            begin : WRITER
                integer w;
                for (w = 0; w < 8; w = w + 1) begin
                    write_word(8'hD0 + w[DATA_WIDTH-1:0]);
                end
            end
            begin : READER
                integer r;
                // Small initial delay so there's data to read
                #(RCLK_PERIOD * 3);
                for (r = 0; r < 8; r = r + 1) begin
                    read_word;
                end
            end
        join

        // Drain remaining
        #(RCLK_PERIOD * 4);
        while (rempty !== 1'b1) begin
            read_word;
            #(RCLK_PERIOD * 2);
        end

        // ================================================================
        // TEST 6: Burst write and burst read with different speeds
        // ================================================================
        $display("\n===== TEST 6: Burst write / burst read =====");

        for (i = 0; i < FIFO_DEPTH; i = i + 1) begin
            write_word(8'hE0 + i[DATA_WIDTH-1:0]);
        end

        #(RCLK_PERIOD * 4);

        for (i = 0; i < FIFO_DEPTH; i = i + 1) begin
            read_word;
        end

        #(RCLK_PERIOD * 4);

        // ================================================================
        // Summary
        // ================================================================
        $display("\n========================================");
        $display("  TEST SUMMARY");
        $display("========================================");
        $display("  Total writes : %0d", write_count);
        $display("  Total reads  : %0d", read_count);
        $display("  Errors       : %0d", error_count);
        if (error_count == 0)
            $display("  RESULT: ALL TESTS PASSED");
        else
            $display("  RESULT: FAILED (%0d errors)", error_count);
        $display("========================================\n");

        #(WCLK_PERIOD * 10);
        $finish;
    end

    // Watchdog timer — prevent simulation from hanging
    initial begin
        #1000000;
        $display("[TIMEOUT] Simulation exceeded time limit");
        $finish;
    end

endmodule
