`timescale 1ns / 1ps

module tb_neural_spike_top;

    reg pl_clk_100 = 1'b0;
    always #5.000 pl_clk_100 = ~pl_clk_100;

    reg        pl_resetn;
    reg  [3:0] btn;
    reg  [3:0] dip_sw;

    wire [3:0]  led;
    wire        dp_video_clk;
    wire        dp_hsync, dp_vsync, dp_de;
    wire [35:0] dp_pixel;
    wire        ad2_spike_flag, ad2_valid, ad2_dac_pwm;
    wire [1:0]  ad2_cluster_id;
    wire [3:0]  ad2_event_cnt;

    neural_spike_top dut (
        .pl_clk_100      (pl_clk_100),
        .pl_resetn       (pl_resetn),
        .ext_pixel_clk   (1'b0),
        .ext_pixel_rst_n (1'b0),
        .btn             (btn),
        .dip_sw          (dip_sw),
        .led             (led),
        .ext_active_in   (1'b0),
        .ext_sample_in   (16'd0),
        .ext_channel_in  (2'd0),
        .ext_valid_in    (1'b0),
        .soft_pause_in   (1'b0),
        .soft_reset_in   (1'b0),
        .soft_sens_en_in (1'b0),
        .soft_sens_sel_in(2'd0),
        .clk_proc_out    (),
        .rst_n_proc_out  (),
        .total_spikes_out(),
        .count_u1_out    (),
        .count_u2_out    (),
        .count_u3_out    (),
        .ch0_spikes_out  (),
        .ch1_spikes_out  (),
        .ch2_spikes_out  (),
        .ch3_spikes_out  (),
        .rate_u1_out     (),
        .rate_u2_out     (),
        .rate_u3_out     (),
        .latency_cyc_out (),
        .dp_video_clk    (dp_video_clk),
        .dp_hsync       (dp_hsync),
        .dp_vsync       (dp_vsync),
        .dp_de          (dp_de),
        .dp_pixel       (dp_pixel),
        .ad2_spike_flag (ad2_spike_flag),
        .ad2_valid      (ad2_valid),
        .ad2_cluster_id (ad2_cluster_id),
        .ad2_event_cnt  (ad2_event_cnt),
        .ad2_dac_pwm    (ad2_dac_pwm)
    );

    integer clk_in_line   = 0;
    integer de_in_line    = 0;
    integer line_len      = 0;
    integer line_de       = 0;
    integer lines_checked = 0;
    integer nonblack      = 0;
    integer errors        = 0;
    reg     hs_q = 0;

    always @(posedge dp_video_clk) begin
        hs_q <= dp_hsync;
        clk_in_line <= clk_in_line + 1;
        if (dp_de) begin
            de_in_line  <= de_in_line + 1;
            if (dp_pixel != 36'd0) nonblack <= nonblack + 1;
        end

        if (dp_hsync && !hs_q) begin
            line_len     = clk_in_line;
            line_de      = de_in_line;
            clk_in_line <= 1;
            de_in_line  <= 0;
            lines_checked = lines_checked + 1;

            $display("[LINE %0d @ %0t ns] line_length=%0d (exp 1650), active_pixels=%0d (exp 1280), nonblack=%0d",
                     lines_checked, $time, line_len, line_de, nonblack);

            if (lines_checked > 1) begin
                if (line_len != 1650) begin
                    errors = errors + 1;
                    $display("[ERR] Line length mismatch: %0d != 1650", line_len);
                end
                if (line_de != 1280) begin
                    errors = errors + 1;
                    $display("[ERR] Active DE count mismatch: %0d != 1280", line_de);
                end
            end
        end
    end

    integer spike_events = 0;
    always @(posedge ad2_valid) begin
        spike_events = spike_events + 1;
        if (spike_events <= 10)
            $display("[EVENT @ %0t ns] Unit ID = %0d | Event Cnt = 0x%0h",
                     $time, ad2_cluster_id, ad2_event_cnt);
    end

    real t_last = 0.0, t_now = 0.0, period_ns = 0.0;
    integer pclk_n = 0;
    always @(posedge dp_video_clk) begin
        pclk_n = pclk_n + 1;
        if (pclk_n == 1000) t_last = $realtime;
        if (pclk_n == 2000) begin
            t_now = $realtime;
            period_ns = (t_now - t_last) / 1000.0;
            $display("[CLK] Pixel clock period = %0.4f ns (%0.3f MHz, expected 74.250)",
                     period_ns, 1000.0 / period_ns);
        end
    end

    initial begin
        $display("===============================================================");
        $display("  NEURAL SPIKE TOP-LEVEL TESTBENCH (DisplayPort live video)");
        $display("===============================================================");
        pl_resetn = 1'b0;
        btn       = 4'b0000;
        dip_sw    = 4'b0010;
        #200;
        pl_resetn = 1'b1;

        wait (lines_checked >= 5);
        #1000;

        $display("===============================================================");
        if (errors == 0 && period_ns > 13.40 && period_ns < 13.54 && nonblack > 0)
            $display("  RESULT: PASS - 720p60 Live-Video timing & RGB graphics VERIFIED!");
        else
            $display("  RESULT: FAIL - %0d timing errors, nonblack=%0d", errors, nonblack);
        $display("  Spike classification events observed: %0d", spike_events);
        $display("  LEDs = 4'b%04b", led);
        $display("===============================================================");
        $finish;
    end

endmodule
