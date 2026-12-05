`timescale 1ns / 1ps

module tb_spike_sort_pipeline;

    parameter CLK_FREQ       = 150_000_000;
    parameter SAMPLE_RATE    = 30_000;
    parameter NUM_CHANNELS   = 4;
    parameter DATA_WIDTH     = 16;
    parameter FEATURE_WIDTH  = 16;
    parameter NUM_CLUSTERS   = 3;

    localparam CLK_PERIOD_NS = 6.667;
    localparam SAMPLE_PERIOD = CLK_FREQ / SAMPLE_RATE;

    localparam SIM_DURATION_NS = 45_000_000;

    reg clk;
    reg rst_n;

    initial clk = 1'b0;
    always #(CLK_PERIOD_NS / 2.0) clk = ~clk;

    wire [DATA_WIDTH-1:0]    sample_out;
    wire [1:0]               channel_id;
    wire                     data_valid;
    wire [3:0]               spike_active;

    wire                     spike_detected;
    wire [1:0]               spike_channel;
    wire [DATA_WIDTH-1:0]    spike_peak;

    wire                     feature_valid;
    wire [1:0]               feature_channel;
    wire [FEATURE_WIDTH-1:0] feature_peak_val;
    wire [FEATURE_WIDTH-1:0] feature_width;
    wire [FEATURE_WIDTH-1:0] feature_area;

    wire                     cluster_valid;
    wire [1:0]               cluster_channel;
    wire [1:0]               cluster_id;

    reg  [DATA_WIDTH-1:0]    threshold;

    spike_sort_pipeline #(
        .CLK_FREQ       (CLK_FREQ),
        .SAMPLE_RATE    (SAMPLE_RATE),
        .NUM_CHANNELS   (NUM_CHANNELS),
        .DATA_WIDTH     (DATA_WIDTH),
        .FEATURE_WIDTH  (FEATURE_WIDTH),
        .NUM_CLUSTERS   (NUM_CLUSTERS)
    ) dut (
        .clk             (clk),
        .rst_n           (rst_n),

        .threshold       (threshold),
        .pause_in        (1'b0),

        .ext_active_in   (1'b0),
        .ext_sample_in   (16'd0),
        .ext_channel_in  (2'd0),
        .ext_valid_in    (1'b0),

        .sample_out      (sample_out),
        .channel_id      (channel_id),
        .data_valid      (data_valid),
        .spike_active    (spike_active),

        .spike_detected  (spike_detected),
        .spike_channel   (spike_channel),
        .spike_peak      (spike_peak),

        .feature_valid   (feature_valid),
        .feature_channel (feature_channel),
        .feature_peak_val(feature_peak_val),
        .feature_width   (feature_width),
        .feature_area    (feature_area),

        .cluster_valid   (cluster_valid),
        .cluster_channel (cluster_channel),
        .cluster_id      (cluster_id)
    );

    integer spike_count_total;
    integer spike_count_ch [0:NUM_CHANNELS-1];
    integer cluster_count  [0:NUM_CLUSTERS-1];
    integer sample_count;
    integer feature_count;

    integer last_spike_time [0:NUM_CHANNELS-1];
    integer min_isi, max_isi;

    always @(posedge clk) begin
        if (data_valid) begin
            sample_count = sample_count + 1;

            if (sample_count % 10000 == 0) begin
                $display("[%0t ns] Sample #%0d: ch=%0d, value=%0d (signed)",
                         $time, sample_count, channel_id, $signed(sample_out));
            end
        end
    end

    always @(posedge clk) begin
        if (spike_detected) begin
            spike_count_total = spike_count_total + 1;
            spike_count_ch[spike_channel] = spike_count_ch[spike_channel] + 1;

            $display("[%0t ns] SPIKE DETECTED #%0d: ch=%0d, peak=%0d",
                     $time, spike_count_total, spike_channel, $signed(spike_peak));

            if (last_spike_time[spike_channel] != 0) begin
                if (($time - last_spike_time[spike_channel]) < min_isi || min_isi == 0)
                    min_isi = $time - last_spike_time[spike_channel];
                if (($time - last_spike_time[spike_channel]) > max_isi)
                    max_isi = $time - last_spike_time[spike_channel];
            end
            last_spike_time[spike_channel] = $time;
        end
    end

    always @(posedge clk) begin
        if (feature_valid) begin
            feature_count = feature_count + 1;
            $display("[%0t ns] FEATURE #%0d: ch=%0d, peak=%0d, width=%0d, area=%0d",
                     $time, feature_count, feature_channel,
                     $signed(feature_peak_val), feature_width, $signed(feature_area));
        end
    end

    always @(posedge clk) begin
        if (cluster_valid) begin
            cluster_count[cluster_id] = cluster_count[cluster_id] + 1;
            $display("[%0t ns] CLUSTER ASSIGN: ch=%0d → cluster=%0d",
                     $time, cluster_channel, cluster_id);
        end
    end

    reg [3:0] spike_active_prev;
    always @(posedge clk) begin
        if (rst_n) begin

            if (spike_active != spike_active_prev) begin
                if (spike_active & ~spike_active_prev)
                    $display("[%0t ns] Spike waveform START on channels: %b",
                             $time, spike_active & ~spike_active_prev);
                if (~spike_active & spike_active_prev)
                    $display("[%0t ns] Spike waveform END on channels: %b",
                             $time, ~spike_active & spike_active_prev);
            end
            spike_active_prev <= spike_active;
        end else begin
            spike_active_prev <= 4'd0;
        end
    end

    integer ci_init;
    initial begin

        spike_count_total = 0;
        sample_count      = 0;
        feature_count     = 0;
        min_isi           = 0;
        max_isi           = 0;
        for (ci_init = 0; ci_init < NUM_CHANNELS; ci_init = ci_init + 1) begin
            spike_count_ch[ci_init]  = 0;
            last_spike_time[ci_init] = 0;
        end
        for (ci_init = 0; ci_init < NUM_CLUSTERS; ci_init = ci_init + 1)
            cluster_count[ci_init] = 0;

        threshold = 16'd3000;

        rst_n = 1'b0;
        #100;
        @(posedge clk);
        rst_n = 1'b1;
        $display("[%0t ns] ===== RESET RELEASED =====", $time);
        $display("[%0t ns] Spike detection threshold = %0d", $time, threshold);

        $display("[%0t ns] --- Phase 1: Default threshold ---", $time);
        #(SIM_DURATION_NS / 2);

        threshold = 16'd5000;
        $display("[%0t ns] --- Phase 2: Threshold raised to %0d ---", $time, threshold);
        #(SIM_DURATION_NS / 2);

        $display("");
        $display("================================================================");
        $display("  SPIKE SORT PIPELINE — SIMULATION SUMMARY");
        $display("================================================================");
        $display("  Simulation time  : %0t ns", $time);
        $display("  Total samples    : %0d", sample_count);
        $display("  Total spikes     : %0d", spike_count_total);
        $display("  Features extracted: %0d", feature_count);
        $display("  ---- Per-Channel Spike Counts ----");
        for (ci_init = 0; ci_init < NUM_CHANNELS; ci_init = ci_init + 1)
            $display("    Channel %0d : %0d spikes", ci_init, spike_count_ch[ci_init]);
        $display("  ---- Cluster Distribution ----");
        for (ci_init = 0; ci_init < NUM_CLUSTERS; ci_init = ci_init + 1)
            $display("    Cluster %0d : %0d assignments", ci_init, cluster_count[ci_init]);
        $display("================================================================");

        if (spike_count_total == 0)
            $display("  ** WARNING: No spikes detected! Check threshold or spike_gen. **");
        else
            $display("  PASS: Spikes detected successfully.");

        if (feature_count > 0)
            $display("  PASS: Feature extraction operational.");
        else
            $display("  ** WARNING: No features extracted! **");

        if (cluster_count[0] > 0 || cluster_count[1] > 0 || cluster_count[2] > 0)
            $display("  PASS: Cluster assignment operational.");
        else
            $display("  ** WARNING: No cluster assignments made! **");

        $display("================================================================");
        $display("  Simulation complete.");
        $display("================================================================");
        $finish;
    end

    initial begin
        $dumpfile("spike_sort_pipeline.vcd");
        $dumpvars(0, tb_spike_sort_pipeline);
    end

    initial begin
        #(SIM_DURATION_NS * 2);
        $display("ERROR: Simulation timeout — exceeded maximum duration!");
        $finish;
    end

endmodule
