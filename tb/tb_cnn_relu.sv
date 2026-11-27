`timescale 1ns / 1ps

module tb_cnn_relu;

    logic signed [31:0] conv_out [0:7];
    wire signed [31:0] conv_relu [0:7];

    cnn_relu dut (
        .conv_out(conv_out),
        .conv_relu(conv_relu)
    );

    initial begin
        conv_out[0] = 12;
        conv_out[1] = 148;
        conv_out[2] = -470;
        conv_out[3] = -746;
        conv_out[4] = 209;
        conv_out[5] = 102;
        conv_out[6] = -14;
        conv_out[7] = -12;

        #10;

        for (int f = 0; f < 8; f++) begin

            $display("Filter %0d: Input=%0d Output=%0d",
                     f, conv_out[f], conv_relu[f]);

            if (conv_relu[f] !==
                ((conv_out[f] < 0) ? 32'sd0 : conv_out[f]))
                $fatal(1, "Incorrect ReLU result");

        end

        $display("PASS: ReLU");
        $finish;
    end

endmodule