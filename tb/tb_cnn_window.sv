`timescale 1ns / 1ps

module tb_cnn_window;

    logic clk = 0;
    logic rst = 1;
    logic pixel_get = 0;
    logic signed [7:0] pixel_data = 0;

    wire signed [7:0] win [0:2][0:2];
    wire win_valid;
    wire [4:0] row, col;

    integer valid_count = 0;

    cnn_window dut (
        .clk(clk),
        .rst(rst),
        .pixel_get(pixel_get),
        .pixel_data(pixel_data),
        .win(win),
        .win_valid(win_valid),
        .row(row),
        .col(col)
    );

    always #5 clk = ~clk;

    initial begin

        repeat (2) @(negedge clk);
        rst = 0;

        // Send 784 pixels to the sliding window
        for (int i = 0; i < 784; i++) begin

            pixel_get = 1;
            pixel_data = i % 100;

            @(negedge clk);

            if (win_valid) begin
                valid_count++;

                for (int r = 0; r < 3; r++)
                    for (int c = 0; c < 3; c++)
                        if (win[r][c] !==
                            $signed(8'((i-58+r*28+c)%100)))
                            $fatal(1, "Incorrect window at pixel %0d", i);
            end
        end

        pixel_get = 0;

        $display("Total valid windows: %0d", valid_count);

        if (valid_count != 676)
            $fatal(1, "Incorrect number of windows");

        $display("PASS: Sliding window");
        $finish;

    end

endmodule