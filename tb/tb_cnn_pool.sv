`timescale 1ns / 1ps

module tb_cnn_pool;

    logic clk = 0;
    logic rst = 1;
    logic enable = 0;
    logic group_sel = 0;

    logic [4:0] row, col;

    logic signed [31:0] conv_relu [0:7];

    wire signed [31:0] pooled [0:3];
    wire [10:0] feature_idx [0:3];
    wire pool_valid;

    integer count = 0;
    integer expected;

    cnn_pool dut (
        .clk(clk),
        .rst(rst),
        .enable(enable),
        .group_sel(group_sel),
        .row(row),
        .col(col),
        .conv_relu(conv_relu),
        .pooled(pooled),
        .feature_idx(feature_idx),
        .pool_valid(pool_valid)
    );

    always #5 clk = ~clk;

    initial begin

        repeat (2) @(negedge clk);
        rst = 0;
        enable = 1;

        for (int r = 0; r < 26; r++) begin
            for (int c = 0; c < 26; c++) begin

                row = r;
                col = c;

                for (int f = 0; f < 8; f++)
                    conv_relu[f] = r*26 + c + f;

                for (int g = 0; g < 2; g++) begin

                    group_sel = g;

                    @(negedge clk);

                    if (r%2 == 1 && c%2 == 1) begin

                        if (!pool_valid)
                            $fatal(1, "Missing pool_valid");

                        for (int l = 0; l < 4; l++) begin

                            expected = r*26 + c + g*4 + l;

                            if (pooled[l] !== 32'(expected))
                                $fatal(1, "Wrong pooling result");

                            if (feature_idx[l] !=
                                (g*4+l)*169+(r/2)*13+c/2)
                                $fatal(1, "Wrong feature index");

                        end

                        count = count + 4;

                    end else if (pool_valid)
                        $fatal(1, "Unexpected pool_valid");

                end
            end
        end

        $display("Total pooled features: %0d", count);

        if (count != 1352)
            $fatal(1, "Incorrect feature count");

        $display("PASS: Max pooling");

        $finish;

    end

endmodule