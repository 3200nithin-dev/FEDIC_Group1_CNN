`timescale 1ns / 1ps

module cnn_window #(
    parameter DATA_WIDTH = 8
)(
    input logic clk,
    input logic rst,
    input logic pixel_get,
    input logic signed [DATA_WIDTH-1:0] pixel_data,

    output logic signed [DATA_WIDTH-1:0] win [0:2][0:2],
    output logic win_valid,
    output logic [4:0] row,
    output logic [4:0] col
);

    logic signed [DATA_WIDTH-1:0] line_buf_0 [0:27];
    logic signed [DATA_WIDTH-1:0] line_buf_1 [0:27];

    logic [4:0] win_row;
    logic [4:0] win_col;

    always_ff @(posedge clk) begin
        if (rst) begin
            win_row <= 0;
            win_col <= 0;
            win_valid <= 0;
            row <= 0;
            col <= 0;

            for (int i = 0; i < 28; i++) begin
                line_buf_0[i] <= 0;
                line_buf_1[i] <= 0;
            end

            for (int r = 0; r < 3; r++)
                for (int c = 0; c < 3; c++)
                    win[r][c] <= 0;

        end else begin
            win_valid <= 0;

            if (pixel_get) begin

                // Shift the two line buffers
                for (int i = 27; i > 0; i--) begin
                    line_buf_0[i] <= line_buf_0[i-1];
                    line_buf_1[i] <= line_buf_1[i-1];
                end

                line_buf_0[0] <= pixel_data;
                line_buf_1[0] <= line_buf_0[27];

                // First row of the window
                win[0][0] <= win[0][1];
                win[0][1] <= win[0][2];
                win[0][2] <= line_buf_1[27];

                // Second row of the window
                win[1][0] <= win[1][1];
                win[1][1] <= win[1][2];
                win[1][2] <= line_buf_0[27];

                // Third row of the window
                win[2][0] <= win[2][1];
                win[2][1] <= win[2][2];
                win[2][2] <= pixel_data;

                // Check whether the 3x3 window is valid
                if (win_row >= 2 && win_col >= 2) begin
                    win_valid <= 1;
                    row <= win_row - 2;
                    col <= win_col - 2;
                end

                // Update input pixel coordinates
                if (win_col == 27) begin
                    win_col <= 0;
                    win_row <= win_row + 1;
                end else begin
                    win_col <= win_col + 1;
                end
            end
        end
    end

endmodule