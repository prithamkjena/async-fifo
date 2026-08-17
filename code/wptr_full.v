//============================================================================
// Module : wptr_full
// Description : Write pointer controller for the asynchronous FIFO.
//               Maintains a binary write pointer and its Gray-code
//               equivalent. Generates the FIFO-full flag by comparing
//               the Gray-coded write pointer with the synchronized
//               Gray-coded read pointer (wq2_rptr) from the read
//               clock domain. Also produces wclken to gate memory
//               writes when full.
//============================================================================

module wptr_full #(
    parameter ADDR_WIDTH = 4
) (
    input  wire                  wclk,
    input  wire                  wrst_n,
    input  wire                  winc,
    input  wire [ADDR_WIDTH:0]   wq2_rptr,   // rptr synced into wclk domain
    output reg  [ADDR_WIDTH:0]   wptr,       // Gray-coded write pointer
    output wire [ADDR_WIDTH-1:0] waddr,      // binary write address to memory
    output reg                   wfull,
    output wire                  wclken      // write clock enable to memory
);

    reg [ADDR_WIDTH:0] wbin;

    // Binary write address (lower bits of the binary pointer)
    assign waddr  = wbin[ADDR_WIDTH-1:0];

    // Write clock enable — gate writes when FIFO is full
    assign wclken = winc & ~wfull;

    // Next values
    wire [ADDR_WIDTH:0] wbin_next  = wbin + (winc & ~wfull);
    wire [ADDR_WIDTH:0] wptr_next  = (wbin_next >> 1) ^ wbin_next;

    // Full condition (Cummings' method):
    //   The write Gray pointer's top two bits are inverted compared to the
    //   synchronized read Gray pointer, and the remaining bits are equal.
    wire wfull_next = (wptr_next == {~wq2_rptr[ADDR_WIDTH:ADDR_WIDTH-1],
                                      wq2_rptr[ADDR_WIDTH-2:0]});

    always @(posedge wclk or negedge wrst_n) begin
        if (!wrst_n) begin
            wbin  <= {(ADDR_WIDTH+1){1'b0}};
            wptr  <= {(ADDR_WIDTH+1){1'b0}};
            wfull <= 1'b0;
        end else begin
            wbin  <= wbin_next;
            wptr  <= wptr_next;
            wfull <= wfull_next;
        end
    end

endmodule
