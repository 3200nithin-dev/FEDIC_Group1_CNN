`timescale 1ns / 1ps

module cnn_conv (
    input logic clk,
    input logic rst,
    input logic start,

    input logic signed [7:0] win [0:2][0:2],

    output logic signed [31:0] conv_out [0:7],
    output logic done
);

    logic [71:0] conv_rom [0:7];

    initial $readmemh("weights_cv.mem", conv_rom);

    logic [2:0] filter;
    logic [3:0] tap;
    logic busy;

    logic signed [7:0] pixel;
    logic signed [7:0] weight;
    logic signed [15:0] product;
    logic signed [31:0] accum;

    assign pixel = win[tap/3][tap%3];

    assign weight =
        $signed(conv_rom[filter][(9-tap)*8-1 -: 8]);

    // Only one multiplier
    assign product = pixel * weight;

    always_ff @(posedge clk) begin
        if (rst) begin
            filter <= 0;
            tap <= 0;
            accum <= 0;
            busy <= 0;
            done <= 0;

            for (int f = 0; f < 8; f++)
                conv_out[f] <= 0;

        end else begin
            done <= 0;

            if (!busy) begin
                if (start) begin
                    filter <= 0;
                    tap <= 0;
                    accum <= 0;
                    busy <= 1;
                end
            end else begin

                if (tap == 8) begin

                    conv_out[filter] <= accum + product;
                    accum <= 0;
                    tap <= 0;

                    if (filter == 7) begin
                        busy <= 0;
                        done <= 1;
                    end else begin
                        filter <= filter + 1;
                    end

                end else begin
                    accum <= accum + product;
                    tap <= tap + 1;
                end
            end
        end
    end

endmodule