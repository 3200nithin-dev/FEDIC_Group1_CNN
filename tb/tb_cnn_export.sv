`timescale 1ns / 1ns

module tb_cnn_export;

    localparam DATA_WIDTH = 8;
    localparam IMG_SIZE = 784;
    localparam NUM_IMGS = 10;
    localparam CLK_PERIOD = 40;

    localparam string EXPORT_DIR =
        "../../../../../export";

    logic clk = 0;
    logic rst = 1;
    logic start = 0;

    logic signed [DATA_WIDTH-1:0] pixel_data = 0;

    wire pixel_get;
    wire done;
    wire [9:0] result;

    integer img_mem [0:IMG_SIZE-1];
    logic signed [39:0] golden_scores [0:9];

    integer f_img, f_out, scan_res;
    integer captured;
    integer pooled_groups;
    integer expected_class;
    integer cycles;
    integer errors = 0;

    string file_name;

    cnn_top #(
        .DATA_WIDTH(DATA_WIDTH)
    ) dut (
        .clk(clk),
        .rst(rst),
        .start(start),
        .pixel_data(pixel_data),
        .pixel_get(pixel_get),
        .done(done),
        .result(result)
    );

    always #(CLK_PERIOD/2) clk = ~clk;

    initial begin

        f_out = $fopen(
            "../../../../../hardware_output.txt", "w"
        );

        if (f_out == 0)
            $fatal(1, "Cannot open output file");

        repeat (3) @(negedge clk);
        rst = 0;

        for (int n = 0; n < NUM_IMGS; n++) begin

            // Load input image

            file_name = $sformatf(
                "%s/image_data_%0d.txt",
                EXPORT_DIR, n
            );

            f_img = $fopen(file_name, "r");

            if (f_img == 0)
                $fatal(1, "Cannot open %s", file_name);

            for (int i = 0; i < IMG_SIZE; i++) begin
                scan_res = $fscanf(
                    f_img, "%d", img_mem[i]
                );

                if (scan_res != 1)
                    $fatal(1, "Cannot read input pixel");
            end

            $fclose(f_img);


            // Load Python golden scores

            file_name = $sformatf(
                "%s/golden_output_%0d.txt",
                EXPORT_DIR, n
            );

            f_img = $fopen(file_name, "r");

            if (f_img == 0)
                $fatal(1, "Cannot open %s", file_name);

            for (int k = 0; k < 10; k++) begin
                scan_res = $fscanf(
                    f_img, "%d", golden_scores[k]
                );

                if (scan_res != 1)
                    $fatal(1, "Cannot read golden score");
            end

            $fclose(f_img);


            // Determine expected class

            expected_class = 0;

            for (int k = 1; k < 10; k++)
                if (golden_scores[k] >
                    golden_scores[expected_class])
                    expected_class = k;


            // Start CNN

            @(negedge clk);

            start = 1;
            pixel_data = img_mem[0];

            captured = 0;
            pooled_groups = 0;
            cycles = 0;

            @(negedge clk);

            start = 0;

            $display("Processing image %0d", n);


            // Stream pixels and wait for completion

            while (!done) begin

                if (captured < IMG_SIZE)
                    pixel_data = img_mem[captured];
                else
                    pixel_data = 0;

                @(posedge clk);

                if (pixel_get) begin

                    if (captured >= IMG_SIZE)
                        $fatal(1, "Too many input pixels");

                    captured++;
                end

                if (dut.pool_valid)
                    pooled_groups++;

                @(negedge clk);

                cycles++;

                if (cycles > 100000)
                    $fatal(1, "CNN simulation timeout");

                if (!done && result !== 10'd0)
                    $fatal(1, "Result asserted too early");

            end


            // Check number of accepted pixels

            if (captured != 784)
                $fatal(1, "Incorrect input pixel count");

            if (pooled_groups != 338)
                $fatal(1, "Incorrect pooling group count");


            // Compare all ten FC scores

            for (int k = 0; k < 10; k++) begin

                if (dut.fc_accum[k] !== golden_scores[k])
                    $fatal(1,
                        "Image %0d Class %0d: Actual=%0d Expected=%0d",
                        n, k, dut.fc_accum[k],
                        golden_scores[k]);

            end


            // Compare predicted class

            if (result !== (10'b1 << expected_class))
                $fatal(1, "Incorrect classification");


            $display(
                "PASS Image %0d: Predicted=%0d Expected=%0d",
                n, $clog2(result), expected_class
            );

            $display("Accepted pixels: %0d", captured);
            $display("Pooled features: %0d", pooled_groups*4);
            $display("Processing cycles: %0d", cycles);

            $fdisplay(f_out, "%0d", $clog2(result));


            // Verify outputs remain stable

            repeat (3) begin
                @(negedge clk);

                if (!done ||
                    result !== (10'b1 << expected_class))
                    $fatal(1, "Output not held stable");
            end

        end

        $fclose(f_out);

        $display("================================");
        $display("PASS: All 10 images verified");
        $display("PASS: All 100 FC scores matched");
        $display("================================");

        $finish;

    end

endmodule
