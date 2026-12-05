`timescale 1ns / 1ps

module tb_dashboard_display;

    parameter PIXEL_CLK_PERIOD = 13.468;

    parameter PROC_CLK_PERIOD  = 6.667;

    reg clk_pixel;
    reg clk_proc;
    reg rst_n;

    initial begin
        clk_pixel = 1'b0;
        forever #(PIXEL_CLK_PERIOD / 2.0) clk_pixel = ~clk_pixel;
    end

    initial begin
        clk_proc = 1'b0;
        forever #(PROC_CLK_PERIOD / 2.0) clk_proc = ~clk_proc;
    end

    wire        h_sync;
    wire        v_sync;
    wire        active_video;
    wire [11:0] pixel_x;
    wire [11:0] pixel_y;
    wire [23:0] rgb_pixel;

    wire [3:0]  vga_r, vga_g, vga_b;
    wire        vga_hsync, vga_vsync;

    reg [15:0] sample_data;
    reg [1:0]  sample_channel;
    reg        sample_valid;
    reg        spike_detected;
    reg [1:0]  spike_channel;
    reg        cluster_valid;
    reg [1:0]  cluster_id;
    reg signed [15:0] feat_1, feat_2;
    reg [7:0]  rate_u1, rate_u2, rate_u3;
    reg [31:0] total_spikes;
    reg [15:0] latency_clk_cycles;
    reg [3:0]  event_counter;

    hdmi_timing_gen u_timing_gen (
        .pixel_clk    (clk_pixel),
        .rst_n        (rst_n),
        .h_sync       (h_sync),
        .v_sync       (v_sync),
        .active_video (active_video),
        .pixel_x      (pixel_x),
        .pixel_y      (pixel_y)
    );

    dashboard_renderer u_renderer (
        .clk_pixel          (clk_pixel),
        .clk_proc           (clk_proc),
        .rst_n              (rst_n),
        .pixel_x            (pixel_x),
        .pixel_y            (pixel_y),
        .active_video       (active_video),
        .sample_data        (sample_data),
        .sample_channel     (sample_channel),
        .sample_valid       (sample_valid),
        .spike_detected     (spike_detected),
        .spike_channel      (spike_channel),
        .cluster_valid      (cluster_valid),
        .cluster_id         (cluster_id),
        .feat_1             (feat_1),
        .feat_2             (feat_2),
        .rate_u1            (rate_u1),
        .rate_u2            (rate_u2),
        .rate_u3            (rate_u3),
        .total_spikes       (total_spikes),
        .latency_clk_cycles (latency_clk_cycles),
        .event_counter      (event_counter),
        .rgb_pixel          (rgb_pixel)
    );

    hdmi_transmitter u_transmitter (
        .pixel_clk    (clk_pixel),
        .rst_n        (rst_n),
        .red_in       (rgb_pixel[23:16]),
        .green_in     (rgb_pixel[15:8]),
        .blue_in      (rgb_pixel[7:0]),
        .h_sync       (h_sync),
        .v_sync       (v_sync),
        .active_video (active_video),
        .tmds_red     (),
        .tmds_green   (),
        .tmds_blue    (),
        .tmds_clk_sym (),
        .vga_r        (vga_r),
        .vga_g        (vga_g),
        .vga_b        (vga_b),
        .vga_hsync    (vga_hsync),
        .vga_vsync    (vga_vsync)
    );

    integer line_count;
    initial begin
        $display("=== STARTING ON-CHIP DASHBOARD DISPLAY TESTBENCH ===");
        rst_n              = 1'b0;
        sample_data        = 16'd0;
        sample_channel     = 2'd0;
        sample_valid       = 1'b0;
        spike_detected     = 1'b0;
        spike_channel      = 2'd0;
        cluster_valid      = 1'b0;
        cluster_id         = 2'd0;
        feat_1             = 16'sh0500;
        feat_2             = -16'sh0300;
        rate_u1            = 8'd14;
        rate_u2            = 8'd9;
        rate_u3            = 8'd22;
        total_spikes       = 32'd142;
        latency_clk_cycles = 16'd1234;
        event_counter      = 4'hA;
        line_count         = 0;

        #100;
        rst_n = 1'b1;
        $display("[INFO] Reset released, waiting for video scan...");

        #200;
        cluster_valid = 1'b1;
        cluster_id = 2'd0;
        feat_1 = 16'sh0800;
        feat_2 = -16'sh0400;
        #PROC_CLK_PERIOD;
        cluster_valid = 1'b0;

        repeat (1000) begin
            @(posedge h_sync);
            line_count = line_count + 1;
            if (line_count % 100 == 0) begin
                $display("[INFO] Scanned %0d video lines. Pixel X=%0d, Y=%0d, Active=%0b",
                         line_count, pixel_x, pixel_y, active_video);
            end
        end

        $display("=== DASHBOARD DISPLAY TESTBENCH COMPLETED SUCCESSFULLY ===");
        $finish;
    end

endmodule
