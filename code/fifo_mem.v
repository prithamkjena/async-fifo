//============================================================================
// Module : fifo_mem
// Description : Simple dual-port RAM used as FIFO storage.
//               Write port is clocked by wclk and gated by wclken.
//               Read port is asynchronous (combinational), addressed
//               by raddr.
//============================================================================

module fifo_mem #(
    parameter DATA_WIDTH = 8,
    parameter ADDR_WIDTH = 4
) (
    input  wire                    wclk,
    input  wire                    wclken,
    input  wire [ADDR_WIDTH-1:0]   waddr,
    input  wire [DATA_WIDTH-1:0]   wdata,
    input  wire [ADDR_WIDTH-1:0]   raddr,
    output wire [DATA_WIDTH-1:0]   rdata
);

    // Memory array: 2^ADDR_WIDTH entries, each DATA_WIDTH bits wide
    reg [DATA_WIDTH-1:0] mem [0:(1<<ADDR_WIDTH)-1];

    // Write port — synchronous to wclk, gated by wclken
    always @(posedge wclk) begin
        if (wclken)
            mem[waddr] <= wdata;
    end

    // Read port — asynchronous (combinational)
    assign rdata = mem[raddr];

endmodule
