`timescale 1ns / 1ps

module cnn_relu (
    input  logic signed [31:0] conv_out [0:7],
    output logic signed [31:0] conv_relu [0:7]
);

    always_comb begin
        for (int f = 0; f < 8; f++) begin
            if (conv_out[f] < 0)
                conv_relu[f] = 0;
            else
                conv_relu[f] = conv_out[f];
        end
    end

endmodule