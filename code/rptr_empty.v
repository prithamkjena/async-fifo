//============================================================================
// Module : rptr_empty
// Description : Read pointer controller for the asynchronous FIFO.
//               Maintains a binary read pointer and its Gray-code
//               equivalent. Generates the FIFO-empty flag by comparing
//               the Gray-coded read pointer with the synchronized
//               Gray-coded write pointer (rq2_wptr) from the write
//               clock domain.
//============================================================================

module rptr_empty #(
    parameter ADDR_WIDTH = 4
) (
    input  wire                  rclk,
    input  wire                  rrst_n,
    input  wire                  rinc,
    input  wire [ADDR_WIDTH:0]   rq2_wptr,   // wptr synced into rclk domain
    output reg  [ADDR_WIDTH:0]   rptr,       // Gray-coded read pointer
    output wire [ADDR_WIDTH-1:0] raddr,      // binary read address to memory
    output reg                   rempty
);

    reg [ADDR_WIDTH:0] rbin;

    // Binary read address (lower bits of the binary pointer)
    assign raddr = rbin[ADDR_WIDTH-1:0];

    // Next values
    wire [ADDR_WIDTH:0] rbin_next  = rbin + (rinc & ~rempty);
    wire [ADDR_WIDTH:0] rptr_next  = (rbin_next >> 1) ^ rbin_next;

    // Empty condition:
    //   The read Gray pointer equals the synchronized write Gray pointer.
    wire rempty_next = (rptr_next == rq2_wptr);

    always @(posedge rclk or negedge rrst_n) begin
        if (!rrst_n) begin
            rbin   <= {(ADDR_WIDTH+1){1'b0}};
            rptr   <= {(ADDR_WIDTH+1){1'b0}};
            rempty <= 1'b1;  // FIFO starts empty
        end else begin
            rbin   <= rbin_next;
            rptr   <= rptr_next;
            rempty <= rempty_next;
        end
    end

endmodule
