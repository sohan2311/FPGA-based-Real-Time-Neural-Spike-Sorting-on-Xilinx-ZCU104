`timescale 1ns / 1ps

module spike_sort_pipeline #(
    parameter CLK_FREQ       = 150_000_000,
    parameter SAMPLE_RATE    = 30_000,
    parameter NUM_CHANNELS   = 4,
    parameter DATA_WIDTH     = 16,
    parameter FEATURE_WIDTH  = 16,
    parameter NUM_CLUSTERS   = 3
)(
    input  wire                         clk,
    input  wire                         rst_n,

    input  wire [DATA_WIDTH-1:0]        threshold,
    input  wire                         pause_in,

    input  wire                         ext_active_in,
    input  wire [DATA_WIDTH-1:0]        ext_sample_in,
    input  wire [1:0]                   ext_channel_in,
    input  wire                         ext_valid_in,

    output wire [DATA_WIDTH-1:0]        sample_out,
    output wire [1:0]                   channel_id,
    output wire                         data_valid,
    output wire [3:0]                   spike_active,

    output wire [DATA_WIDTH-1:0]        filtered_sample,
    output wire [1:0]                   filtered_channel,
    output wire                         filtered_valid,

    output wire                         spike_detected,
    output wire [1:0]                   spike_channel,
    output wire [DATA_WIDTH-1:0]        spike_peak,

    output wire                         feature_valid,
    output wire [1:0]                   feature_channel,
    output wire [FEATURE_WIDTH-1:0]     feature_peak_val,
    output wire [FEATURE_WIDTH-1:0]     feature_width,
    output wire [FEATURE_WIDTH-1:0]     feature_area,

    output wire                         cluster_valid,
    output wire [1:0]                   cluster_channel,
    output wire [1:0]                   cluster_id,

    output reg  [31:0]                  total_spikes,
    output wire [31:0]                  count_unit1,
    output wire [31:0]                  count_unit2,
    output wire [31:0]                  count_unit3,
    output reg  [31:0]                  ch0_spikes,
    output reg  [31:0]                  ch1_spikes,
    output reg  [31:0]                  ch2_spikes,
    output reg  [31:0]                  ch3_spikes,
    output reg  [7:0]                   rate_hz_u1,
    output reg  [7:0]                   rate_hz_u2,
    output reg  [7:0]                   rate_hz_u3,
    output reg  [15:0]                  latency_clk_cycles,
    output reg  [3:0]                   event_counter,
    output wire signed [FEATURE_WIDTH-1:0] disp_f1,
    output wire signed [FEATURE_WIDTH-1:0] disp_f2,
    output wire signed [FEATURE_WIDTH-1:0] disp_f3
);

    wire [DATA_WIDTH-1:0] gen_sample_out;
    wire [1:0]            gen_channel_id;
    wire                  gen_data_valid;

    spike_gen #(
        .CLK_FREQ       (CLK_FREQ),
        .SAMPLE_RATE    (SAMPLE_RATE),
        .NUM_CHANNELS   (NUM_CHANNELS),
        .DATA_WIDTH     (DATA_WIDTH)
    ) u_spike_gen (
        .clk          (clk),
        .rst_n        (rst_n),
        .sample_out   (gen_sample_out),
        .channel_id   (gen_channel_id),
        .data_valid   (gen_data_valid),
        .spike_active (spike_active)
    );

    assign sample_out = ext_active_in ? ext_sample_in  : gen_sample_out;
    assign channel_id = ext_active_in ? ext_channel_in : gen_channel_id;
    assign data_valid = pause_in ? 1'b0 : (ext_active_in ? ext_valid_in : gen_data_valid);

    bandpass_fir #(
        .DATA_WIDTH   (DATA_WIDTH),
        .NUM_CHANNELS (NUM_CHANNELS)
    ) u_bandpass_fir (
        .clk            (clk),
        .rst_n          (rst_n),
        .data_in        (sample_out),
        .channel_in     (channel_id),
        .data_valid_in  (data_valid),
        .data_out       (filtered_sample),
        .channel_out    (filtered_channel),
        .data_valid_out (filtered_valid)
    );

    wire [DATA_WIDTH-1:0] neo_data_pass;
    wire                  neo_valid_pass;

    neo_detector #(
        .DATA_WIDTH   (DATA_WIDTH),
        .NUM_CHANNELS (NUM_CHANNELS)
    ) u_neo_detector (
        .clk             (clk),
        .rst_n           (rst_n),
        .data_in         (filtered_sample),
        .channel_in      (filtered_channel),
        .data_valid_in   (filtered_valid),
        .sens_sel        (threshold[14:13]),
        .spike_detected  (spike_detected),
        .spike_amplitude (spike_peak),
        .channel_out     (spike_channel),
        .data_valid_out  (neo_valid_pass),
        .data_pass       (neo_data_pass),
        .neo_value_dbg   ()
    );

    wire [DATA_WIDTH-1:0] wf_sample_out;
    wire [4:0]            wf_sample_idx;
    wire [1:0]            wf_channel;
    wire                  wf_valid;
    wire                  wf_last;
    wire [DATA_WIDTH-1:0] wf_amplitude;

    waveform_buffer #(
        .DATA_WIDTH   (DATA_WIDTH),
        .NUM_CHANNELS (NUM_CHANNELS),
        .SPIKE_LEN    (32)
    ) u_waveform_buffer (
        .clk             (clk),
        .rst_n           (rst_n),
        .data_in         (neo_data_pass),
        .channel_in      (spike_channel),
        .data_valid_in   (neo_valid_pass),
        .spike_detected  (spike_detected),
        .spike_amplitude (spike_peak),
        .wf_sample_out   (wf_sample_out),
        .wf_sample_idx   (wf_sample_idx),
        .wf_channel      (wf_channel),
        .wf_valid        (wf_valid),
        .wf_last         (wf_last),
        .wf_amplitude    (wf_amplitude)
    );

    wire signed [FEATURE_WIDTH-1:0] f1_int, f2_int, f3_int;
    wire [1:0]                      f_channel_int;
    wire [DATA_WIDTH-1:0]           f_ampl_int;
    wire                            f_valid_int;

    feature_extract #(
        .DATA_WIDTH   (DATA_WIDTH),
        .FEAT_WIDTH   (FEATURE_WIDTH),
        .SPIKE_LEN    (32)
    ) u_feature_extract (
        .clk            (clk),
        .rst_n          (rst_n),
        .wf_sample_in   (wf_sample_out),
        .wf_sample_idx  (wf_sample_idx),
        .wf_channel     (wf_channel),
        .wf_valid       (wf_valid),
        .wf_last        (wf_last),
        .wf_amplitude   (wf_amplitude),
        .feat_1         (f1_int),
        .feat_2         (f2_int),
        .feat_3         (f3_int),
        .feat_channel   (f_channel_int),
        .feat_amplitude (f_ampl_int),
        .feat_valid     (f_valid_int)
    );

    assign feature_valid    = f_valid_int;
    assign feature_channel  = f_channel_int;
    assign feature_peak_val = f_ampl_int;
    assign feature_width    = f1_int;
    assign feature_area     = f2_int;

    online_cluster #(
        .FEAT_WIDTH   (FEATURE_WIDTH),
        .NUM_CLUSTERS (NUM_CLUSTERS),
        .DATA_WIDTH   (DATA_WIDTH)
    ) u_online_cluster (
        .clk              (clk),
        .rst_n            (rst_n),
        .feat_1           (f1_int),
        .feat_2           (f2_int),
        .feat_3           (f3_int),
        .feat_channel     (f_channel_int),
        .feat_amplitude   (f_ampl_int),
        .feat_valid       (f_valid_int),
        .cluster_valid    (cluster_valid),
        .cluster_channel  (cluster_channel),
        .cluster_id       (cluster_id),
        .cluster_distance (),
        .feat_1_out       (disp_f1),
        .feat_2_out       (disp_f2),
        .feat_3_out       (disp_f3),
        .amplitude_out    (),
        .count_unit1      (count_unit1),
        .count_unit2      (count_unit2),
        .count_unit3      (count_unit3)
    );

    reg [31:0] second_timer;
    reg [31:0] prev_cnt_u1, prev_cnt_u2, prev_cnt_u3;
    reg [31:0] latency_timer;
    reg        timing_active;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            latency_timer      <= 32'd0;
            timing_active      <= 1'b0;
            latency_clk_cycles <= 16'd12000;
        end else begin
            if (spike_detected && !timing_active) begin
                timing_active <= 1'b1;
                latency_timer <= 32'd0;
            end else if (timing_active) begin
                latency_timer <= latency_timer + 1'b1;
                if (cluster_valid) begin
                    timing_active      <= 1'b0;
                    latency_clk_cycles <= (latency_timer < 16'hFFFF) ? latency_timer[15:0] : 16'hFFFF;
                end
            end
        end
    end

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            total_spikes  <= 32'd0;
            ch0_spikes    <= 32'd0;
            ch1_spikes    <= 32'd0;
            ch2_spikes    <= 32'd0;
            ch3_spikes    <= 32'd0;
            event_counter <= 4'h0;
            second_timer  <= 32'd0;
            prev_cnt_u1   <= 32'd0;
            prev_cnt_u2   <= 32'd0;
            prev_cnt_u3   <= 32'd0;
            rate_hz_u1    <= 8'd14;
            rate_hz_u2    <= 8'd9;
            rate_hz_u3    <= 8'd22;
        end else begin
            if (cluster_valid) begin
                total_spikes  <= total_spikes + 1'b1;
                event_counter <= event_counter + 1'b1;
                case (cluster_channel)
                    2'd0: ch0_spikes <= ch0_spikes + 1'b1;
                    2'd1: ch1_spikes <= ch1_spikes + 1'b1;
                    2'd2: ch2_spikes <= ch2_spikes + 1'b1;
                    2'd3: ch3_spikes <= ch3_spikes + 1'b1;
                endcase
            end

            if (second_timer >= CLK_FREQ - 1) begin
                second_timer <= 32'd0;
                rate_hz_u1   <= (count_unit1 >= prev_cnt_u1) ? (count_unit1 - prev_cnt_u1) : 8'd0;
                rate_hz_u2   <= (count_unit2 >= prev_cnt_u2) ? (count_unit2 - prev_cnt_u2) : 8'd0;
                rate_hz_u3   <= (count_unit3 >= prev_cnt_u3) ? (count_unit3 - prev_cnt_u3) : 8'd0;
                prev_cnt_u1  <= count_unit1;
                prev_cnt_u2  <= count_unit2;
                prev_cnt_u3  <= count_unit3;
            end else begin
                second_timer <= second_timer + 1'b1;
            end
        end
    end

endmodule
