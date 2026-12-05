`timescale 1ns / 1ps

module strip_chart (
    input  wire        clk_pixel,
    input  wire        clk_proc,
    input  wire        rst_n,
    input  wire [11:0] pixel_x,
    input  wire [11:0] pixel_y,

    input  wire [15:0] sample_data,
    input  wire [1:0]  sample_channel,
    input  wire        sample_valid,
    input  wire        spike_detected,
    input  wire [1:0]  spike_channel,

    output reg  [23:0] rgb_out,
    output reg         hit
);

    localparam X_MIN = 12'd30;
    localparam X_MAX = 12'd610;
    localparam Y_MIN = 12'd55;
    localparam Y_MAX = 12'd365;

    localparam Y_CH0 = 12'd105;
    localparam Y_CH1 = 12'd175;
    localparam Y_CH2 = 12'd245;
    localparam Y_CH3 = 12'd315;

    localparam [23:0] COLOR_CH0 = 24'h00FF87;
    localparam [23:0] COLOR_CH1 = 24'h00E5FF;
    localparam [23:0] COLOR_CH2 = 24'hFFD166;
    localparam [23:0] COLOR_CH3 = 24'hFF2A85;
    localparam [23:0] COLOR_GRID= 24'h162438;
    localparam [23:0] COLOR_BASE= 24'h1F3552;
    localparam [23:0] COLOR_BG  = 24'h0E1626;
    localparam [23:0] COLOR_FLAG= 24'hFFFFFF;

    reg signed [7:0] wave_mem_ch0 [0:511];
    reg signed [7:0] wave_mem_ch1 [0:511];
    reg signed [7:0] wave_mem_ch2 [0:511];
    reg signed [7:0] wave_mem_ch3 [0:511];

    reg [8:0] wr_ptr;
    reg [8:0] spike_marker_x [0:3];
    reg       spike_marker_active [0:3];
    reg [1:0] decim_cnt;
    reg signed [7:0] peak_hold [0:3];
    wire signed [7:0] cur_s8 = $signed(sample_data[15:8]);
    wire [7:0] cur_abs  = cur_s8[7] ? (~cur_s8 + 8'd1) : cur_s8;
    wire signed [7:0] prev_s8 = peak_hold[sample_channel];
    wire [7:0] prev_abs = prev_s8[7] ? (~prev_s8 + 8'd1) : prev_s8;

    always @(posedge clk_proc or negedge rst_n) begin
        if (!rst_n) begin
            wr_ptr <= 9'd0;
            decim_cnt <= 2'd0;
            peak_hold[0] <= 8'sd0;
            peak_hold[1] <= 8'sd0;
            peak_hold[2] <= 8'sd0;
            peak_hold[3] <= 8'sd0;
            spike_marker_x[0] <= 9'd0;
            spike_marker_x[1] <= 9'd0;
            spike_marker_x[2] <= 9'd0;
            spike_marker_x[3] <= 9'd0;
            spike_marker_active[0] <= 1'b0;
            spike_marker_active[1] <= 1'b0;
            spike_marker_active[2] <= 1'b0;
            spike_marker_active[3] <= 1'b0;
        end else begin
            if (sample_valid) begin
                if (decim_cnt == 2'd0) begin
                    peak_hold[sample_channel] <= cur_s8;
                end else if (cur_abs > prev_abs) begin
                    peak_hold[sample_channel] <= cur_s8;
                end

                if (sample_channel == 2'd3) begin
                    if (decim_cnt == 2'd3) begin
                        wave_mem_ch0[wr_ptr] <= peak_hold[0];
                        wave_mem_ch1[wr_ptr] <= peak_hold[1];
                        wave_mem_ch2[wr_ptr] <= peak_hold[2];
                        wave_mem_ch3[wr_ptr] <= (cur_abs > prev_abs) ? cur_s8 : prev_s8;

                        if (spike_marker_active[0] && (spike_marker_x[0] == wr_ptr + 9'd1)) spike_marker_active[0] <= 1'b0;
                        if (spike_marker_active[1] && (spike_marker_x[1] == wr_ptr + 9'd1)) spike_marker_active[1] <= 1'b0;
                        if (spike_marker_active[2] && (spike_marker_x[2] == wr_ptr + 9'd1)) spike_marker_active[2] <= 1'b0;
                        if (spike_marker_active[3] && (spike_marker_x[3] == wr_ptr + 9'd1)) spike_marker_active[3] <= 1'b0;
                        wr_ptr    <= wr_ptr + 1'b1;
                        decim_cnt <= 2'd0;
                    end else begin
                        decim_cnt <= decim_cnt + 1'b1;
                    end
                end
            end

            if (spike_detected) begin
                spike_marker_x[spike_channel]      <= wr_ptr;
                spike_marker_active[spike_channel] <= 1'b1;
            end
        end
    end

    wire in_panel = (pixel_x >= X_MIN && pixel_x <= X_MAX && pixel_y >= Y_MIN && pixel_y <= Y_MAX);
    wire [8:0] x_offset = pixel_x - X_MIN;
    wire [8:0] rd_addr  = (wr_ptr + x_offset) & 9'h1FF;

    wire signed [7:0] s0 = wave_mem_ch0[rd_addr];
    wire signed [7:0] s1 = wave_mem_ch1[rd_addr];
    wire signed [7:0] s2 = wave_mem_ch2[rd_addr];
    wire signed [7:0] s3 = wave_mem_ch3[rd_addr];

    wire signed [11:0] off0 = {{5{s0[7]}}, s0[7:1]};
    wire signed [11:0] off1 = {{5{s1[7]}}, s1[7:1]};
    wire signed [11:0] off2 = {{5{s2[7]}}, s2[7:1]};
    wire signed [11:0] off3 = {{5{s3[7]}}, s3[7:1]};

    wire [11:0] y_target_ch0 = Y_CH0 - off0;
    wire [11:0] y_target_ch1 = Y_CH1 - off1;
    wire [11:0] y_target_ch2 = Y_CH2 - off2;
    wire [11:0] y_target_ch3 = Y_CH3 - off3;

    reg [11:0] prev_y0, prev_y1, prev_y2, prev_y3;
    always @(posedge clk_pixel or negedge rst_n) begin
        if (!rst_n) begin
            prev_y0 <= Y_CH0;
            prev_y1 <= Y_CH1;
            prev_y2 <= Y_CH2;
            prev_y3 <= Y_CH3;
        end else if (in_panel) begin
            prev_y0 <= y_target_ch0;
            prev_y1 <= y_target_ch1;
            prev_y2 <= y_target_ch2;
            prev_y3 <= y_target_ch3;
        end
    end

    wire use_prev = (pixel_x > X_MIN);
    wire [11:0] py0 = use_prev ? prev_y0 : y_target_ch0;
    wire [11:0] py1 = use_prev ? prev_y1 : y_target_ch1;
    wire [11:0] py2 = use_prev ? prev_y2 : y_target_ch2;
    wire [11:0] py3 = use_prev ? prev_y3 : y_target_ch3;

    wire [11:0] lo_ch0 = (y_target_ch0 < py0) ? y_target_ch0 : py0;
    wire [11:0] hi_ch0 = ((y_target_ch0 > py0) ? y_target_ch0 : py0) + 12'd1;
    wire [11:0] lo_ch1 = (y_target_ch1 < py1) ? y_target_ch1 : py1;
    wire [11:0] hi_ch1 = ((y_target_ch1 > py1) ? y_target_ch1 : py1) + 12'd1;
    wire [11:0] lo_ch2 = (y_target_ch2 < py2) ? y_target_ch2 : py2;
    wire [11:0] hi_ch2 = ((y_target_ch2 > py2) ? y_target_ch2 : py2) + 12'd1;
    wire [11:0] lo_ch3 = (y_target_ch3 < py3) ? y_target_ch3 : py3;
    wire [11:0] hi_ch3 = ((y_target_ch3 > py3) ? y_target_ch3 : py3) + 12'd1;

    wire hit_ch0 = (pixel_y >= lo_ch0 && pixel_y <= hi_ch0);
    wire hit_ch1 = (pixel_y >= lo_ch1 && pixel_y <= hi_ch1);
    wire hit_ch2 = (pixel_y >= lo_ch2 && pixel_y <= hi_ch2);
    wire hit_ch3 = (pixel_y >= lo_ch3 && pixel_y <= hi_ch3);

    wire is_baseline = (pixel_y == Y_CH0 || pixel_y == Y_CH1 || pixel_y == Y_CH2 || pixel_y == Y_CH3) && (pixel_x[2:0] != 3'b000);
    wire is_grid     = (pixel_x[5:0] == 6'd0) || (pixel_y[4:0] == 5'd0);

    wire is_spike_marker = (spike_marker_active[0] && (rd_addr == spike_marker_x[0]) && (pixel_y >= Y_CH0 - 28 && pixel_y <= Y_CH0 + 28)) ||
                           (spike_marker_active[1] && (rd_addr == spike_marker_x[1]) && (pixel_y >= Y_CH1 - 28 && pixel_y <= Y_CH1 + 28)) ||
                           (spike_marker_active[2] && (rd_addr == spike_marker_x[2]) && (pixel_y >= Y_CH2 - 28 && pixel_y <= Y_CH2 + 28)) ||
                           (spike_marker_active[3] && (rd_addr == spike_marker_x[3]) && (pixel_y >= Y_CH3 - 28 && pixel_y <= Y_CH3 + 28));

    always @(*) begin
        if (!in_panel) begin
            rgb_out = 24'd0;
            hit     = 1'b0;
        end else begin
            hit = 1'b1;
            if (is_spike_marker) begin
                rgb_out = COLOR_FLAG;
            end else if (hit_ch0 && (pixel_y >= Y_MIN && pixel_y < Y_CH1 - 15)) begin
                rgb_out = COLOR_CH0;
            end else if (hit_ch1 && (pixel_y >= Y_CH0 + 15 && pixel_y < Y_CH2 - 15)) begin
                rgb_out = COLOR_CH1;
            end else if (hit_ch2 && (pixel_y >= Y_CH1 + 15 && pixel_y < Y_CH3 - 15)) begin
                rgb_out = COLOR_CH2;
            end else if (hit_ch3 && (pixel_y >= Y_CH2 + 15 && pixel_y <= Y_MAX)) begin
                rgb_out = COLOR_CH3;
            end else if (is_baseline) begin
                rgb_out = COLOR_BASE;
            end else if (is_grid) begin
                rgb_out = COLOR_GRID;
            end else begin
                rgb_out = COLOR_BG;
            end
        end
    end

endmodule
