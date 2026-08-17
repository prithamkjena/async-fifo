//============================================================================
// Module : async_fifo
// Description : Parameterized asynchronous FIFO (First-In First-Out) buffer.
//               Uses Gray-code pointers and two-flop synchronizers for
//               safe metastability-hardened clock domain crossing,
//               following the design methodology described by
//               Clifford E. Cummings (Sunburst Design).
//
// Parameters  : DATA_WIDTH — width of each data word (default 8)
//               ADDR_WIDTH — log2 of FIFO depth   (default 4, depth = 16)
//
// Ports       :
//   Write domain (wclk)
//     wclk     — write clock
//     wrst_n   — active-low asynchronous write reset
//     winc     — write increment (write enable)
//     wdata    — data to write
//     wfull    — high when FIFO is full (do not write)
//
//   Read domain (rclk)
//     rclk     — read clock
//     rrst_n   — active-low asynchronous read reset
//     rinc     — read increment (read enable)
//     rdata    — data read from FIFO
//     rempty   — high when FIFO is empty (do not read)
//============================================================================

module async_fifo #(
    parameter DATA_WIDTH = 8,
    parameter ADDR_WIDTH = 4
) (
    // Write interface
    input  wire                    wclk,
    input  wire                    wrst_n,
    input  wire                    winc,
    input  wire [DATA_WIDTH-1:0]   wdata,
    output wire                    wfull,

    // Read interface
    input  wire                    rclk,
    input  wire                    rrst_n,
    input  wire                    rinc,
    output wire [DATA_WIDTH-1:0]   rdata,
    output wire                    rempty
);

    //------------------------------------------------------------------------
    // Internal signals
    //------------------------------------------------------------------------
    wire [ADDR_WIDTH-1:0]  waddr;
    wire [ADDR_WIDTH-1:0]  raddr;
    wire [ADDR_WIDTH:0]    wptr;
    wire [ADDR_WIDTH:0]    rptr;
    wire [ADDR_WIDTH:0]    rq2_wptr;   // wptr synced to rclk domain
    wire [ADDR_WIDTH:0]    wq2_rptr;   // rptr synced to wclk domain
    wire                   wclken;

    //------------------------------------------------------------------------
    // FIFO Memory (Dual Port RAM)
    //------------------------------------------------------------------------
    fifo_mem #(
        .DATA_WIDTH (DATA_WIDTH),
        .ADDR_WIDTH (ADDR_WIDTH)
    ) u_fifo_mem (
        .wclk   (wclk),
        .wclken (wclken),
        .waddr  (waddr),
        .wdata  (wdata),
        .raddr  (raddr),
        .rdata  (rdata)
    );

    //------------------------------------------------------------------------
    // FIFO wptr & full
    //------------------------------------------------------------------------
    wptr_full #(
        .ADDR_WIDTH (ADDR_WIDTH)
    ) u_wptr_full (
        .wclk     (wclk),
        .wrst_n   (wrst_n),
        .winc     (winc),
        .wq2_rptr (wq2_rptr),
        .wptr     (wptr),
        .waddr    (waddr),
        .wfull    (wfull),
        .wclken   (wclken)
    );

    //------------------------------------------------------------------------
    // FIFO rptr & empty
    //------------------------------------------------------------------------
    rptr_empty #(
        .ADDR_WIDTH (ADDR_WIDTH)
    ) u_rptr_empty (
        .rclk     (rclk),
        .rrst_n   (rrst_n),
        .rinc     (rinc),
        .rq2_wptr (rq2_wptr),
        .rptr     (rptr),
        .raddr    (raddr),
        .rempty   (rempty)
    );

    //------------------------------------------------------------------------
    // Synchronizers — move Gray-coded pointers across domains
    //------------------------------------------------------------------------

    // sync_w2r: Sync write pointer → read clock domain
    sync #(
        .ADDR_WIDTH (ADDR_WIDTH)
    ) sync_w2r (
        .clk    (rclk),
        .rst_n  (rrst_n),
        .d_in   (wptr),
        .d_out  (rq2_wptr)
    );

    // sync_r2w: Sync read pointer → write clock domain
    sync #(
        .ADDR_WIDTH (ADDR_WIDTH)
    ) sync_r2w (
        .clk    (wclk),
        .rst_n  (wrst_n),
        .d_in   (rptr),
        .d_out  (wq2_rptr)
    );

endmodule
