`timescale 1ns/1ps

module async_fifo_tb;
    parameter DATA_WIDTH = 8;
    parameter ADDR_WIDTH = 4; // Depth = 16

    reg                   wclk = 0, wrst_n = 0, winc = 0;
    reg  [DATA_WIDTH-1:0] wdata = 0;
    wire                  wfull;

    reg                   rclk = 0, rrst_n = 0, rinc = 0;
    wire [DATA_WIDTH-1:0] rdata;
    wire                  rempty;

    // Asynchronous Clocks: 100 MHz Write (10ns), 40 MHz Read (25ns)
    always #5.0  wclk = ~wclk;
    always #12.5 rclk = ~rclk;

    async_fifo #(
        .DATA_WIDTH(DATA_WIDTH),
        .ADDR_WIDTH(ADDR_WIDTH)
    ) dut (
        .wclk(wclk), .wrst_n(wrst_n), .winc(winc), .wdata(wdata), .wfull(wfull),
        .rclk(rclk), .rrst_n(rrst_n), .rinc(rinc), .rdata(rdata), .rempty(rempty)
    );

    // Reference Scoreboard
    reg [DATA_WIDTH-1:0] ref_mem [0:1023];
    integer wr_cnt = 0;
    integer rd_cnt = 0;
    integer errors = 0;
    integer i;

    initial begin
        $dumpfile("async_fifo.vcd");
        $dumpvars(0, async_fifo_tb);

        // Reset both domains
        #30 wrst_n = 1; rrst_n = 1;

        // Test 1: Burst write until FIFO goes FULL
        for (i = 0; i < 20; i = i + 1) begin
            @(posedge wclk);
            #1;
            if (!wfull) begin
                winc  = 1;
                wdata = $random & 8'hFF;
                ref_mem[wr_cnt] = wdata;
                wr_cnt = wr_cnt + 1;
            end else begin
                winc = 0;
            end
        end
        @(posedge wclk);
        winc = 0;

        // Test 2: Burst read until FIFO goes EMPTY
        #50;
        for (i = 0; i < 20; i = i + 1) begin
            @(posedge rclk);
            #1;
            if (!rempty) begin
                if (rdata !== ref_mem[rd_cnt]) begin
                    $display("ERROR at index %0d: Expected %h, Got %h", rd_cnt, ref_mem[rd_cnt], rdata);
                    errors = errors + 1;
                end
                rd_cnt = rd_cnt + 1;
                rinc = 1;
            end else begin
                rinc = 0;
            end
        end
        @(posedge rclk);
        rinc = 0;

        // Test 3: Simultaneous randomized read/write stress test
        fork
            begin
                for (i = 0; i < 100; i = i + 1) begin
                    @(posedge wclk);
                    #1;
                    if (($random % 2) && !wfull) begin
                        winc  = 1;
                        wdata = $random & 8'hFF;
                        ref_mem[wr_cnt] = wdata;
                        wr_cnt = wr_cnt + 1;
                    end else begin
                        winc = 0;
                    end
                end
                @(posedge wclk) winc = 0;
            end
            begin
                for (i = 0; i < 100; i = i + 1) begin
                    @(posedge rclk);
                    #1;
                    if (($random % 2) && !rempty) begin
                        if (rdata !== ref_mem[rd_cnt]) begin
                            $display("ERROR at index %0d: Expected %h, Got %h", rd_cnt, ref_mem[rd_cnt], rdata);
                            errors = errors + 1;
                        end
                        rd_cnt = rd_cnt + 1;
                        rinc = 1;
                    end else begin
                        rinc = 0;
                    end
                end
                @(posedge rclk) rinc = 0;
            end
        join

        #100;
        if (errors == 0)
            $display("PASS: Verified %0d writes and %0d reads with 0 errors!", wr_cnt, rd_cnt);
        else
            $display("FAIL: %0d data mismatches detected.", errors);
        $finish;
    end
endmodule
