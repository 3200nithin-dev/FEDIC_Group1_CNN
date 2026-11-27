`timescale 1ns / 1ps

module tb_cnn_fc;

    logic clk = 0;
    logic rst = 1;
    logic valid = 0;

    logic [10:0] feature_idx [0:3];
    logic signed [31:0] pooled [0:3];

    wire signed [39:0] fc_accum [0:9];
    wire [9:0] winner;

    logic [79:0] weights [0:1351];
    logic signed [39:0] expected [0:9];

    integer best;

    cnn_fc dut (
        .clk(clk),
        .rst(rst),
        .valid(valid),
        .feature_idx(feature_idx),
        .pooled(pooled),
        .fc_accum(fc_accum),
        .winner(winner)
    );

    always #5 clk = ~clk;

    initial begin

        $readmemh("weights_fc.mem", weights);

        for (int k = 0; k < 10; k++)
            expected[k] = 0;

        repeat (2) @(negedge clk);
        rst = 0;

        // Test three groups of four features
        for (int g = 0; g < 3; g++) begin

            valid = 1;

            for (int l = 0; l < 4; l++) begin
                feature_idx[l] = g*10 + l*169;
                pooled[l] = (g+1)*20 + l;
            end

            @(negedge clk);

            for (int k = 0; k < 10; k++) begin

                for (int l = 0; l < 4; l++) begin

                    expected[k] += pooled[l] *
                        $signed(weights[feature_idx[l]]
                        [(10-k)*8-1 -: 8]);

                end

                if (fc_accum[k] !== expected[k])
                    $fatal(1, "Wrong FC score %0d", k);

            end
        end

        valid = 0;

        best = 0;

        for (int k = 1; k < 10; k++)
            if (expected[k] > expected[best])
                best = k;

        for (int k = 0; k < 10; k++)

            $display("Class %0d: Actual=%0d Expected=%0d",
                     k, fc_accum[k], expected[k]);

        if (winner !== (10'b1 << best))
            $fatal(1, "Wrong winning class");

        $display("PASS: Fully connected layer");

        $finish;

    end

endmodule