`timescale 1ns / 1ps

module dashboard_renderer (
    input  wire        clk_pixel,
    input  wire        clk_proc,
    input  wire        rst_n,
    input  wire [11:0] pixel_x,
    input  wire [11:0] pixel_y,
    input  wire        active_video,

    input  wire [15:0] sample_data,
    input  wire [1:0]  sample_channel,
    input  wire        sample_valid,
    input  wire        spike_detected,
    input  wire [1:0]  spike_channel,
    input  wire        cluster_valid,
    input  wire [1:0]  cluster_id,
    input  wire signed [15:0] feat_1,
    input  wire signed [15:0] feat_2,
    input  wire [7:0]  rate_u1,
    input  wire [7:0]  rate_u2,
    input  wire [7:0]  rate_u3,
    input  wire [31:0] total_spikes,
    input  wire [15:0] latency_clk_cycles,
    input  wire [3:0]  event_counter,

    output reg  [23:0] rgb_pixel
);

    localparam [23:0] COLOR_BG_DEEP    = 24'h080C16;
    localparam [23:0] COLOR_HDR_BG     = 24'h0E1B2E;
    localparam [23:0] COLOR_CYAN_LINE  = 24'h00D4FF;
    localparam [23:0] COLOR_PANEL_BORD = 24'h1F3554;
    localparam [23:0] COLOR_CORNER     = 24'h00FF87;
    localparam [23:0] COLOR_WHITE      = 24'hFFFFFF;

    wire [23:0] rgb_strip;
    wire        hit_strip;
    wire [23:0] rgb_scatter;
    wire        hit_scatter;
    wire [23:0] rgb_bar;
    wire        hit_bar;
    wire [23:0] rgb_hud;
    wire        hit_hud;

    strip_chart u_strip_chart (
        .clk_pixel      (clk_pixel),
        .clk_proc       (clk_proc),
        .rst_n          (rst_n),
        .pixel_x        (pixel_x),
        .pixel_y        (pixel_y),
        .sample_data    (sample_data),
        .sample_channel (sample_channel),
        .sample_valid   (sample_valid),
        .spike_detected (spike_detected),
        .spike_channel  (spike_channel),
        .rgb_out        (rgb_strip),
        .hit            (hit_strip)
    );

    scatter_plot u_scatter_plot (
        .clk_pixel     (clk_pixel),
        .clk_proc      (clk_proc),
        .rst_n         (rst_n),
        .pixel_x       (pixel_x),
        .pixel_y       (pixel_y),
        .cluster_valid (cluster_valid),
        .cluster_id    (cluster_id),
        .feat_1        (feat_1),
        .feat_2        (feat_2),
        .rgb_out       (rgb_scatter),
        .hit           (hit_scatter)
    );

    bar_chart u_bar_chart (
        .clk_pixel (clk_pixel),
        .rst_n     (rst_n),
        .pixel_x   (pixel_x),
        .pixel_y   (pixel_y),
        .rate_u1   (rate_u1),
        .rate_u2   (rate_u2),
        .rate_u3   (rate_u3),
        .rgb_out   (rgb_bar),
        .hit       (hit_bar)
    );

    telemetry_hud u_telemetry_hud (
        .clk_pixel          (clk_pixel),
        .rst_n              (rst_n),
        .pixel_x            (pixel_x),
        .pixel_y            (pixel_y),
        .total_spikes       (total_spikes),
        .latency_clk_cycles (latency_clk_cycles),
        .event_counter      (event_counter),
        .rgb_out            (rgb_hud),
        .hit                (hit_hud)
    );

    wire is_header = (pixel_y <= 12'd44);
    wire is_header_line = (pixel_y == 12'd44 || pixel_y == 12'd45);

    wire p1_border = (pixel_x == 12'd29 || pixel_x == 12'd611) && (pixel_y >= 12'd54 && pixel_y <= 12'd366) ||
                     (pixel_y == 12'd54 || pixel_y == 12'd366) && (pixel_x >= 12'd29 && pixel_x <= 12'd611);

    wire p2_border = (pixel_x == 12'd669 || pixel_x == 12'd1251) && (pixel_y >= 12'd54 && pixel_y <= 12'd366) ||
                     (pixel_y == 12'd54  || pixel_y == 12'd366)  && (pixel_x >= 12'd669 && pixel_x <= 12'd1251);

    wire p3_border = (pixel_x == 12'd29 || pixel_x == 12'd611) && (pixel_y >= 12'd404 && pixel_y <= 12'd686) ||
                     (pixel_y == 12'd404 || pixel_y == 12'd686) && (pixel_x >= 12'd29 && pixel_x <= 12'd611);

    wire p4_border = (pixel_x == 12'd669 || pixel_x == 12'd1251) && (pixel_y >= 12'd404 && pixel_y <= 12'd686) ||
                     (pixel_y == 12'd404  || pixel_y == 12'd686)  && (pixel_x >= 12'd669 && pixel_x <= 12'd1251);

    wire is_corner = (pixel_x == 12'd29  && pixel_y == 12'd54)  || (pixel_x == 12'd611  && pixel_y == 12'd54)  ||
                     (pixel_x == 12'd29  && pixel_y == 12'd366) || (pixel_x == 12'd611  && pixel_y == 12'd366) ||
                     (pixel_x == 12'd669 && pixel_y == 12'd54)  || (pixel_x == 12'd1251 && pixel_y == 12'd54)  ||
                     (pixel_x == 12'd669 && pixel_y == 12'd366) || (pixel_x == 12'd1251 && pixel_y == 12'd366) ||
                     (pixel_x == 12'd29  && pixel_y == 12'd404) || (pixel_x == 12'd611  && pixel_y == 12'd404) ||
                     (pixel_x == 12'd29  && pixel_y == 12'd686) || (pixel_x == 12'd611  && pixel_y == 12'd686) ||
                     (pixel_x == 12'd669 && pixel_y == 12'd404) || (pixel_x == 12'd1251 && pixel_y == 12'd404) ||
                     (pixel_x == 12'd669 && pixel_y == 12'd686) || (pixel_x == 12'd1251 && pixel_y == 12'd686);

    wire title_text_area = (pixel_y >= 12'd16 && pixel_y <= 12'd30) && (pixel_x >= 12'd40 && pixel_x <= 12'd520);
    wire subtitle_area   = (pixel_y >= 12'd18 && pixel_y <= 12'd28) && (pixel_x >= 12'd700 && pixel_x <= 12'd1240);

    always @(*) begin
        if (!active_video) begin
            rgb_pixel = 24'd0;
        end else if (is_corner) begin
            rgb_pixel = COLOR_CORNER;
        end else if (p1_border || p2_border || p3_border || p4_border) begin
            rgb_pixel = COLOR_PANEL_BORD;
        end else if (hit_strip) begin
            rgb_pixel = rgb_strip;
        end else if (hit_scatter) begin
            rgb_pixel = rgb_scatter;
        end else if (hit_bar) begin
            rgb_pixel = rgb_bar;
        end else if (hit_hud) begin
            rgb_pixel = rgb_hud;
        end else if (is_header_line) begin
            rgb_pixel = COLOR_CYAN_LINE;
        end else if (is_header) begin
            if (title_text_area && (pixel_x[2:0] != 3'b000) && (pixel_y[1:0] != 2'b00))
                rgb_pixel = COLOR_CYAN_LINE;
            else if (subtitle_area && (pixel_x[1:0] != 2'b00))
                rgb_pixel = COLOR_WHITE;
            else
                rgb_pixel = COLOR_HDR_BG;
        end else begin
            rgb_pixel = COLOR_BG_DEEP;
        end
    end

endmodule
