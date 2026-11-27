`timescale 1ns / 1ps

module tb_cnn_conv;

    logic clk = 0;
    logic rst = 1;
    logic start = 0;
    wire done;

    logic signed [7:0] win [0:2][0:2];
    wire signed [31:0] conv_out [0:7];

    logic [71:0] weights [0:7];

    integer expected;
    integer cycles;

    cnn_conv dut (
        .clk(clk),
        .rst(rst),
        .start(start),
        .win(win),
        .conv_out(conv_out),
        .done(done)
    );

    always #5 clk = ~clk;

    initial begin

        $readmemh("weights_cv.mem", weights);

        // Create a window with nine test values
        for (int r = 0; r < 3; r++)
            for (int c = 0; c < 3; c++)
                win[r][c] = r*3 + c - 4;

        repeat (2) @(negedge clk);

        rst = 0;
        start = 1;

        @(negedge clk);
        start = 0;

        cycles = 0;

        while (!done) begin
            @(negedge clk);
            cycles++;

            if (cycles > 72)
                $fatal(1, "Convolution timeout");
        end

        // Compare all eight filters with expected values
        for (int f = 0; f < 8; f++) begin

            expected = 0;

            for (int r = 0; r < 3; r++)
                for (int c = 0; c < 3; c++)
                    expected += win[r][c] *
                        $signed(weights[f][
                        (9-(r*3+c))*8-1 -: 8]);

            $display("Filter %0d: Actual=%0d Expected=%0d",
                     f, conv_out[f], expected);

            if (conv_out[f] !== 32'(expected))
                $fatal(1, "Wrong filter %0d", f);

        end

        if (cycles != 72)
            $fatal(1, "Incorrect number of MAC cycles");

        $display("Total MAC cycles: %0d", cycles);
        $display("PASS: Convolution");

        $finish;

    end

endmodule