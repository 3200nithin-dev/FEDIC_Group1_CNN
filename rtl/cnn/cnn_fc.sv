`timescale 1ns / 1ps

module cnn_fc (
    input logic clk,
    input logic rst,
    input logic valid,

    input logic [10:0] feature_idx [0:3],
    input logic signed [31:0] pooled [0:3],

    output logic signed [39:0] fc_accum [0:9],
    output logic [9:0] winner
);

    // 1352 features, ten weights per feature
    logic [79:0] fc_rom [0:1351];

    initial $readmemh("weights_fc.mem", fc_rom);

    wire signed [7:0] weight [0:9][0:3];
    wire signed [39:0] product [0:9][0:3];

    logic [3:0] best_idx;

    // 10 classes x 4 input features = 40 multipliers
    for (genvar k = 0; k < 10; k++) begin

        for (genvar l = 0; l < 4; l++) begin

            assign weight[k][l] =
                $signed(fc_rom[feature_idx[l]]
                [(10-k)*8-1 -: 8]);

            assign product[k][l] =
                pooled[l] * weight[k][l];

        end
    end

    // Accumulate four products per class
    always_ff @(posedge clk) begin

        if (rst) begin

            for (int k = 0; k < 10; k++)
                fc_accum[k] <= 0;

        end else if (valid) begin

            for (int k = 0; k < 10; k++) begin

                fc_accum[k] <= fc_accum[k]
                            + product[k][0]
                            + product[k][1]
                            + product[k][2]
                            + product[k][3];

            end
        end
    end

    // Find the class with the highest score
    always_comb begin

        best_idx = 0;

        for (int k = 1; k < 10; k++)
            if (fc_accum[k] > fc_accum[best_idx])
                best_idx = k[3:0];

        winner = 10'b1 << best_idx;

    end

endmodule