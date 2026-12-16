module sync_w2r #(
    parameter ADDR_WIDTH = 4
)(
    input  wire                rclk,
    input  wire                rrst_n,
    input  wire [ADDR_WIDTH:0] wptr,
    output reg  [ADDR_WIDTH:0] rq2_wptr
);
    reg [ADDR_WIDTH:0] rq1_wptr;

    always @(posedge rclk or negedge rrst_n) begin
        if (!rrst_n)
            {rq2_wptr, rq1_wptr} <= 0;
        else
            {rq2_wptr, rq1_wptr} <= {rq1_wptr, wptr};
    end
endmodule
