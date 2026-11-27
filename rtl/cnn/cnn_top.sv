`timescale 1ns / 1ps

module cnn_top #(
    parameter DATA_WIDTH = 8
)(
    input logic clk,
    input logic rst,
    input logic start,
    input logic signed [DATA_WIDTH-1:0] pixel_data,

    output logic pixel_get,
    output logic done,
    output logic [9:0] result
);

    // State machine
    typedef enum logic [3:0] {
        ST_IDLE,
        ST_STREAM_IN,
        ST_CHECK_WINDOW,
        ST_CONV_START,
        ST_CONV_WAIT,
        ST_POOL_G0,
        ST_POOL_G1,
        ST_POOL_DRAIN,
        ST_ARGMAX
    } state_t;

    state_t state;

    logic [9:0] pixel_cnt;
    logic last_pixel;
    logic new_image;

    assign new_image = start && (state == ST_IDLE);

    assign pixel_get = (state == ST_STREAM_IN) && !rst;


    // 1. Sliding window

    wire signed [7:0] win [0:2][0:2];
    wire win_valid;
    wire [4:0] row, col;

    cnn_window window_inst (
        .clk(clk),
        .rst(rst || new_image),
        .pixel_get(pixel_get),
        .pixel_data(pixel_data),
        .win(win),
        .win_valid(win_valid),
        .row(row),
        .col(col)
    );


    // 2. Convolution

    wire signed [31:0] conv_out [0:7];
    wire conv_done;

    cnn_conv conv_inst (
        .clk(clk),
        .rst(rst || new_image),
        .start(state == ST_CONV_START),
        .win(win),
        .conv_out(conv_out),
        .done(conv_done)
    );


    // 3. ReLU

    wire signed [31:0] conv_relu [0:7];

    cnn_relu relu_inst (
        .conv_out(conv_out),
        .conv_relu(conv_relu)
    );


    // 4. Line buffer and max pooling

    wire pool_valid;
    wire signed [31:0] pooled [0:3];
    wire [10:0] feature_idx [0:3];

    cnn_pool pool_inst (
        .clk(clk),
        .rst(rst || new_image),
        .enable(state == ST_POOL_G0 ||
                state == ST_POOL_G1),
        .group_sel(state == ST_POOL_G1),
        .row(row),
        .col(col),
        .conv_relu(conv_relu),
        .pooled(pooled),
        .feature_idx(feature_idx),
        .pool_valid(pool_valid)
    );


    // 5. Fully connected layer

    wire signed [39:0] fc_accum [0:9];
    wire [9:0] best_result;

    cnn_fc fc_inst (
        .clk(clk),
        .rst(rst || new_image),
        .valid(pool_valid),
        .feature_idx(feature_idx),
        .pooled(pooled),
        .fc_accum(fc_accum),
        .winner(best_result)
    );


    // Main state machine

    always_ff @(posedge clk) begin

        if (rst) begin

            state <= ST_IDLE;
            pixel_cnt <= 0;
            last_pixel <= 0;
            result <= 0;
            done <= 0;

        end else begin

            case (state)

                ST_IDLE: begin
                    if (start) begin
                        pixel_cnt <= 0;
                        last_pixel <= 0;
                        result <= 0;
                        done <= 0;
                        state <= ST_STREAM_IN;
                    end
                end

                ST_STREAM_IN: begin

                    last_pixel <= (pixel_cnt == 783);

                    if (pixel_cnt != 783)
                        pixel_cnt <= pixel_cnt + 1;

                    state <= ST_CHECK_WINDOW;

                end

                ST_CHECK_WINDOW: begin

                    if (win_valid)
                        state <= ST_CONV_START;
                    else
                        state <= ST_STREAM_IN;

                end

                ST_CONV_START: begin

                    state <= ST_CONV_WAIT;

                end

                ST_CONV_WAIT: begin

                    if (conv_done)
                        state <= ST_POOL_G0;

                end

                ST_POOL_G0: begin

                    state <= ST_POOL_G1;

                end

                ST_POOL_G1: begin

                    state <= ST_POOL_DRAIN;

                end

                ST_POOL_DRAIN: begin

                    if (last_pixel)
                        state <= ST_ARGMAX;
                    else
                        state <= ST_STREAM_IN;

                end

                ST_ARGMAX: begin

                    result <= best_result;
                    done <= 1;
                    state <= ST_IDLE;

                end

                default: state <= ST_IDLE;

            endcase
        end
    end

endmodule