`timescale 1ns / 1ps

module neural_spike_top #(

    parameter integer DP_PIXEL_ORDER    = 0,

    parameter integer USE_EXT_PIXEL_CLK = 0
)(

    input  wire        pl_clk_100,
    input  wire        pl_resetn,

    input  wire        ext_pixel_clk,
    input  wire        ext_pixel_rst_n,

    input  wire [3:0]  btn,
    input  wire [3:0]  dip_sw,

    output wire [3:0]  led,

    input  wire        ext_active_in,
    input  wire [15:0] ext_sample_in,
    input  wire [1:0]  ext_channel_in,
    input  wire        ext_valid_in,
    input  wire        soft_pause_in,
    input  wire        soft_reset_in,
    input  wire        soft_sens_en_in,
    input  wire [1:0]  soft_sens_sel_in,
    output wire        clk_proc_out,
    output wire        rst_n_proc_out,
    output wire [31:0] total_spikes_out,
    output wire [31:0] count_u1_out,
    output wire [31:0] count_u2_out,
    output wire [31:0] count_u3_out,
    output wire [31:0] ch0_spikes_out,
    output wire [31:0] ch1_spikes_out,
    output wire [31:0] ch2_spikes_out,
    output wire [31:0] ch3_spikes_out,
    output wire [7:0]  rate_u1_out,
    output wire [7:0]  rate_u2_out,
    output wire [7:0]  rate_u3_out,
    output wire [15:0] latency_cyc_out,

    output wire        dp_video_clk,
    output reg         dp_hsync,
    output reg         dp_vsync,
    output reg         dp_de,
    output reg  [35:0] dp_pixel,

    output wire        ad2_spike_flag,
    output wire        ad2_valid,
    output wire [1:0]  ad2_cluster_id,
    output wire [3:0]  ad2_event_cnt,
    output wire        ad2_dac_pwm
);

    wire clk_proc_unbuf, clk_pixel_unbuf;
    wire clk_proc, clk_pixel;
    wire clk_fb, clk_fb_buf;
    wire mmcm_locked;
    wire mmcm_rst = btn[0] | ~pl_resetn;

    MMCME4_BASE #(
        .BANDWIDTH          ("OPTIMIZED"),
        .DIVCLK_DIVIDE      (5),
        .CLKFBOUT_MULT_F    (74.250),
        .CLKFBOUT_PHASE     (0.0),
        .CLKIN1_PERIOD      (10.000),
        .CLKOUT0_DIVIDE_F   (10.000),
        .CLKOUT0_DUTY_CYCLE (0.5),
        .CLKOUT0_PHASE      (0.0),
        .CLKOUT1_DIVIDE     (20),
        .CLKOUT1_DUTY_CYCLE (0.5),
        .CLKOUT1_PHASE      (0.0),
        .CLKOUT2_DIVIDE     (1),
        .CLKOUT3_DIVIDE     (1),
        .CLKOUT4_DIVIDE     (1),
        .CLKOUT5_DIVIDE     (1),
        .CLKOUT6_DIVIDE     (1),
        .STARTUP_WAIT       ("FALSE")
    ) u_mmcm (
        .CLKOUT0      (clk_proc_unbuf),
        .CLKOUT0B     (),
        .CLKOUT1      (clk_pixel_unbuf),
        .CLKOUT1B     (),
        .CLKOUT2      (),
        .CLKOUT2B     (),
        .CLKOUT3      (),
        .CLKOUT3B     (),
        .CLKOUT4      (),
        .CLKOUT5      (),
        .CLKOUT6      (),
        .CLKFBOUT     (clk_fb),
        .CLKFBOUTB    (),
        .LOCKED       (mmcm_locked),
        .CLKIN1       (pl_clk_100),
        .PWRDWN       (1'b0),
        .RST          (mmcm_rst),
        .CLKFBIN      (clk_fb_buf)
    );

    BUFG u_bufg_fb    (.I(clk_fb),          .O(clk_fb_buf));
    BUFG u_bufg_proc  (.I(clk_proc_unbuf),  .O(clk_proc));

    reg [2:0] rst_sync_proc;
    always @(posedge clk_proc or posedge mmcm_rst) begin
        if (mmcm_rst) rst_sync_proc <= 3'b000;
        else          rst_sync_proc <= {rst_sync_proc[1:0], mmcm_locked};
    end
    wire rst_n     = rst_sync_proc[2] && !soft_reset_in;
    wire [1:0] eff_sens_sel = soft_sens_en_in ? soft_sens_sel_in : dip_sw[2:1];

    wire rst_n_pix;
    generate
        if (USE_EXT_PIXEL_CLK != 0) begin : gen_ext_pix_clk
            assign clk_pixel = ext_pixel_clk;
            assign rst_n_pix = ext_pixel_rst_n;
        end else begin : gen_int_pix_clk
            BUFG u_bufg_pixel (.I(clk_pixel_unbuf), .O(clk_pixel));

            reg [2:0] rst_sync_pix;
            always @(posedge clk_pixel or posedge mmcm_rst) begin
                if (mmcm_rst) rst_sync_pix <= 3'b000;
                else          rst_sync_pix <= {rst_sync_pix[1:0], mmcm_locked};
            end
            assign rst_n_pix = rst_sync_pix[2];
        end
    endgenerate

    assign dp_video_clk = clk_pixel;

    wire [15:0] raw_sample;
    wire [1:0]  raw_channel;
    wire        raw_valid;
    wire [3:0]  spike_active;

    wire [15:0] filtered_sample;
    wire [1:0]  filtered_channel;
    wire        filtered_valid;

    wire        spike_detected;
    wire [1:0]  spike_channel;
    wire [15:0] spike_peak;

    wire        cluster_valid;
    wire [1:0]  cluster_channel;
    wire [1:0]  cluster_id;

    wire [31:0] total_spikes;
    wire [31:0] count_u1, count_u2, count_u3;
    wire [7:0]  rate_u1, rate_u2, rate_u3;
    wire [15:0] latency_clk_cycles;
    wire [3:0]  event_counter;
    wire signed [15:0] disp_f1, disp_f2, disp_f3;

    assign clk_proc_out     = clk_proc;
    assign rst_n_proc_out   = rst_sync_proc[2];
    assign total_spikes_out = total_spikes;
    assign count_u1_out     = count_u1;
    assign count_u2_out     = count_u2;
    assign count_u3_out     = count_u3;
    assign rate_u1_out      = rate_u1;
    assign rate_u2_out      = rate_u2;
    assign rate_u3_out      = rate_u3;
    assign latency_cyc_out  = latency_clk_cycles;

    spike_sort_pipeline #(
        .CLK_FREQ       (148_500_000),
        .SAMPLE_RATE    (30_000),
        .NUM_CHANNELS   (4),
        .DATA_WIDTH     (16),
        .FEATURE_WIDTH  (16),
        .NUM_CLUSTERS   (3)
    ) u_pipeline (
        .clk                (clk_proc),
        .rst_n              (rst_n),
        .threshold          ({dip_sw[3], eff_sens_sel, dip_sw[0], 12'd0}),
        .pause_in           (soft_pause_in),
        .ext_active_in      (ext_active_in),
        .ext_sample_in      (ext_sample_in),
        .ext_channel_in     (ext_channel_in),
        .ext_valid_in       (ext_valid_in),
        .sample_out         (raw_sample),
        .channel_id         (raw_channel),
        .data_valid         (raw_valid),
        .spike_active       (spike_active),
        .filtered_sample    (filtered_sample),
        .filtered_channel   (filtered_channel),
        .filtered_valid     (filtered_valid),
        .spike_detected     (spike_detected),
        .spike_channel      (spike_channel),
        .spike_peak         (spike_peak),
        .feature_valid      (),
        .feature_channel    (),
        .feature_peak_val   (),
        .feature_width      (),
        .feature_area       (),
        .cluster_valid      (cluster_valid),
        .cluster_channel    (cluster_channel),
        .cluster_id         (cluster_id),
        .total_spikes       (total_spikes),
        .count_unit1        (count_u1),
        .count_unit2        (count_u2),
        .count_unit3        (count_u3),
        .ch0_spikes         (ch0_spikes_out),
        .ch1_spikes         (ch1_spikes_out),
        .ch2_spikes         (ch2_spikes_out),
        .ch3_spikes         (ch3_spikes_out),
        .rate_hz_u1         (rate_u1),
        .rate_hz_u2         (rate_u2),
        .rate_hz_u3         (rate_u3),
        .latency_clk_cycles (latency_clk_cycles),
        .event_counter      (event_counter),
        .disp_f1            (disp_f1),
        .disp_f2            (disp_f2),
        .disp_f3            (disp_f3)
    );

    wire        h_sync;
    wire        v_sync;
    wire        active_video;
    wire [11:0] pixel_x;
    wire [11:0] pixel_y;

    hdmi_timing_gen u_timing_gen (
        .pixel_clk    (clk_pixel),
        .rst_n        (rst_n_pix),
        .h_sync       (h_sync),
        .v_sync       (v_sync),
        .active_video (active_video),
        .pixel_x      (pixel_x),
        .pixel_y      (pixel_y)
    );

    wire [23:0] rgb_pixel;

    dashboard_renderer u_renderer (
        .clk_pixel          (clk_pixel),
        .clk_proc           (clk_proc),
        .rst_n              (rst_n),
        .pixel_x            (pixel_x),
        .pixel_y            (pixel_y),
        .active_video       (active_video),
        .sample_data        (filtered_sample),
        .sample_channel     (filtered_channel),
        .sample_valid       (filtered_valid),
        .spike_detected     (spike_detected),
        .spike_channel      (spike_channel),
        .cluster_valid      (cluster_valid),
        .cluster_id         (cluster_id),
        .feat_1             (disp_f1),
        .feat_2             (disp_f2),
        .rate_u1            (rate_u1),
        .rate_u2            (rate_u2),
        .rate_u3            (rate_u3),
        .total_spikes       (total_spikes),
        .latency_clk_cycles (latency_clk_cycles),
        .event_counter      (event_counter),
        .rgb_pixel          (rgb_pixel)
    );

    reg hs_d, vs_d, de_d;
    always @(posedge clk_pixel or negedge rst_n_pix) begin
        if (!rst_n_pix) begin
            hs_d <= 1'b0; vs_d <= 1'b0; de_d <= 1'b0;
        end else begin
            hs_d <= h_sync; vs_d <= v_sync; de_d <= active_video;
        end
    end

    wire [7:0] px_r = rgb_pixel[23:16];
    wire [7:0] px_g = rgb_pixel[15:8];
    wire [7:0] px_b = rgb_pixel[7:0];

    always @(posedge clk_pixel or negedge rst_n_pix) begin
        if (!rst_n_pix) begin
            dp_hsync <= 1'b0;
            dp_vsync <= 1'b0;
            dp_de    <= 1'b0;
            dp_pixel <= 36'd0;
        end else begin
            dp_hsync <= hs_d;
            dp_vsync <= vs_d;
            dp_de    <= de_d;
            if (!de_d)
                dp_pixel <= 36'd0;
            else case (DP_PIXEL_ORDER)
                1:       dp_pixel <= {px_b, 4'h0, px_g, 4'h0, px_r, 4'h0};
                2:       dp_pixel <= {px_g, 4'h0, px_b, 4'h0, px_r, 4'h0};
                default: dp_pixel <= {px_r, 4'h0, px_g, 4'h0, px_b, 4'h0};
            endcase
        end
    end

    reg [7:0] flag_stretch;
    always @(posedge clk_proc or negedge rst_n) begin
        if (!rst_n) flag_stretch <= 8'd0;
        else if (spike_detected) flag_stretch <= 8'd149;
        else if (flag_stretch > 0) flag_stretch <= flag_stretch - 1'b1;
    end

    assign ad2_spike_flag = (flag_stretch > 0);
    assign ad2_valid      = cluster_valid;
    assign ad2_cluster_id = cluster_id;
    assign ad2_event_cnt  = event_counter;

    reg [16:0] dac_accum;
    always @(posedge clk_proc or negedge rst_n) begin
        if (!rst_n) dac_accum <= 17'd0;
        else        dac_accum <= dac_accum[15:0] + {~filtered_sample[15], filtered_sample[14:0]};
    end
    assign ad2_dac_pwm = dac_accum[16];

    reg [21:0] led_stretch_u0, led_stretch_u1, led_stretch_u2;
    always @(posedge clk_proc or negedge rst_n) begin
        if (!rst_n) begin
            led_stretch_u0 <= 22'd0;
            led_stretch_u1 <= 22'd0;
            led_stretch_u2 <= 22'd0;
        end else begin
            if (cluster_valid) begin
                case (cluster_id)
                    2'd0: led_stretch_u0 <= 22'd3_000_000;
                    2'd1: led_stretch_u1 <= 22'd3_000_000;
                    2'd2: led_stretch_u2 <= 22'd3_000_000;
                    default: ;
                endcase
            end else begin
                if (led_stretch_u0 > 0) led_stretch_u0 <= led_stretch_u0 - 1'b1;
                if (led_stretch_u1 > 0) led_stretch_u1 <= led_stretch_u1 - 1'b1;
                if (led_stretch_u2 > 0) led_stretch_u2 <= led_stretch_u2 - 1'b1;
            end
        end
    end

    reg [25:0] hb_cnt;
    always @(posedge clk_pixel or negedge rst_n_pix) begin
        if (!rst_n_pix) hb_cnt <= 26'd0;
        else            hb_cnt <= hb_cnt + 1'b1;
    end

    assign led[0] = hb_cnt[25];
    assign led[1] = (led_stretch_u0 > 0);
    assign led[2] = (led_stretch_u1 > 0);
    assign led[3] = (led_stretch_u2 > 0);

endmodule
