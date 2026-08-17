//============================================================================
// Module : sync
// Description : Two-flop synchronizer for safe clock domain crossing.
//               Synchronizes an N-bit Gray-coded pointer from the
//               source clock domain into the destination clock domain.
//
// Instantiated as:
//   sync_r2w — synchronizes rptr into the wclk domain (output: wq2_rptr)
//   sync_w2r — synchronizes wptr into the rclk domain (output: rq2_wptr)
//============================================================================

module sync #(
    parameter ADDR_WIDTH = 4
) (
    input  wire                  clk,
    input  wire                  rst_n,
    input  wire [ADDR_WIDTH:0]   d_in,
    output reg  [ADDR_WIDTH:0]   d_out
);

    reg [ADDR_WIDTH:0] meta;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            meta  <= {(ADDR_WIDTH+1){1'b0}};
            d_out <= {(ADDR_WIDTH+1){1'b0}};
        end else begin
            meta  <= d_in;
            d_out <= meta;
        end
    end

endmodule
