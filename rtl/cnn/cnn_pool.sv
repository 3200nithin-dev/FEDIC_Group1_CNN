`timescale 1ns / 1ps

module cnn_pool (
    input logic clk,
    input logic rst,
    input logic enable,

    input logic group_sel,
    input logic [4:0] row,
    input logic [4:0] col,

    input logic signed [31:0] conv_relu [0:7],

    output logic signed [31:0] pooled [0:3],
    output logic [10:0] feature_idx [0:3],
    output logic pool_valid
);

    // One previous row for each of the eight channels
    logic signed [31:0] line_buf [0:7][0:25];

    // Previous value from the current row
    logic signed [31:0] left [0:7];

    wire [2:0] channel [0:3];

    wire signed [31:0] top_max [0:3];
    wire signed [31:0] bottom_max [0:3];
    wire signed [31:0] max_value [0:3];

    // Four parallel pooling lanes
    for (genvar l = 0; l < 4; l++) begin

        assign channel[l] = {group_sel, 2'(l)};

        assign top_max[l] =
            (line_buf[channel[l]][{col[4:1], 1'b0}] >
             line_buf[channel[l]][col])
            ? line_buf[channel[l]][{col[4:1], 1'b0}]
            : line_buf[channel[l]][col];

        assign bottom_max[l] =
            (left[channel[l]] > conv_relu[channel[l]])
            ? left[channel[l]]
            : conv_relu[channel[l]];

        assign max_value[l] =
            (top_max[l] > bottom_max[l])
            ? top_max[l] : bottom_max[l];

    end

    always_ff @(posedge clk) begin

        if (rst) begin
            pool_valid <= 0;

            for (int f = 0; f < 8; f++) begin
                left[f] <= 0;

                for (int c = 0; c < 26; c++)
                    line_buf[f][c] <= 0;
            end

            for (int l = 0; l < 4; l++) begin
                pooled[l] <= 0;
                feature_idx[l] <= 0;
            end

        end else begin

            pool_valid <= 0;

            if (enable) begin

                for (int l = 0; l < 4; l++) begin

                    // Even row: save values in line buffer
                    if (!row[0])
                        line_buf[channel[l]][col]
                            <= conv_relu[channel[l]];

                    // Odd row, even column: save left value
                    else if (!col[0])
                        left[channel[l]]
                            <= conv_relu[channel[l]];

                    // Odd row, odd column: calculate max
                    else begin
                        pooled[l] <= max_value[l];

                        feature_idx[l] <=
                            channel[l]*169 +
                            (row >> 1)*13 +
                            (col >> 1);
                    end

                end

                if (row[0] && col[0])
                    pool_valid <= 1;

            end
        end
    end

endmodule