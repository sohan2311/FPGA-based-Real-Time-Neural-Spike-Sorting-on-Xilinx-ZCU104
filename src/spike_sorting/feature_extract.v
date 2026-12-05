`timescale 1ns / 1ps

module feature_extract #(
    parameter DATA_WIDTH   = 16,
    parameter FEAT_WIDTH   = 16,
    parameter SPIKE_LEN    = 32,
    parameter NUM_FEATURES = 3,
    parameter COEFF_WIDTH  = 16,
    parameter ACC_WIDTH    = 40
)(
    input  wire                    clk,
    input  wire                    rst_n,

    input  wire [DATA_WIDTH-1:0]   wf_sample_in,
    input  wire [4:0]              wf_sample_idx,
    input  wire [1:0]              wf_channel,
    input  wire                    wf_valid,
    input  wire                    wf_last,
    input  wire [DATA_WIDTH-1:0]   wf_amplitude,

    output reg  signed [FEAT_WIDTH-1:0] feat_1,
    output reg  signed [FEAT_WIDTH-1:0] feat_2,
    output reg  signed [FEAT_WIDTH-1:0] feat_3,
    output reg  [1:0]              feat_channel,
    output reg  [DATA_WIDTH-1:0]   feat_amplitude,
    output reg                     feat_valid
);

    reg signed [COEFF_WIDTH-1:0] W0 [0:SPIKE_LEN-1];
    reg signed [COEFF_WIDTH-1:0] W1 [0:SPIKE_LEN-1];
    reg signed [COEFF_WIDTH-1:0] W2 [0:SPIKE_LEN-1];

    reg signed [DATA_WIDTH-1:0] mean_wf [0:SPIKE_LEN-1];

    initial begin

        mean_wf[ 0] = -16'sd175;  mean_wf[ 1] = -16'sd187;
        mean_wf[ 2] = -16'sd81;   mean_wf[ 3] =  16'sd148;
        mean_wf[ 4] =  16'sd434;  mean_wf[ 5] =  16'sd654;
        mean_wf[ 6] =  16'sd660;  mean_wf[ 7] =  16'sd356;
        mean_wf[ 8] = -16'sd224;  mean_wf[ 9] = -16'sd887;
        mean_wf[10] = -16'sd1312; mean_wf[11] = -16'sd1151;
        mean_wf[12] = -16'sd250;  mean_wf[13] =  16'sd1302;
        mean_wf[14] =  16'sd3154; mean_wf[15] =  16'sd4649;
        mean_wf[16] =  16'sd5377; mean_wf[17] =  16'sd5356;
        mean_wf[18] =  16'sd5295; mean_wf[19] =  16'sd4857;
        mean_wf[20] =  16'sd4144; mean_wf[21] =  16'sd3845;
        mean_wf[22] =  16'sd2697; mean_wf[23] =  16'sd2684;
        mean_wf[24] =  16'sd4080; mean_wf[25] =  16'sd4568;
        mean_wf[26] =  16'sd4541; mean_wf[27] =  16'sd4135;
        mean_wf[28] =  16'sd3124; mean_wf[29] =  16'sd1662;
        mean_wf[30] =  16'sd30;   mean_wf[31] = -16'sd1361;

        W0[ 0] =  16'sd2;    W0[ 1] =  16'sd8;    W0[ 2] =  16'sd20;
        W0[ 3] =  16'sd40;   W0[ 4] =  16'sd65;   W0[ 5] =  16'sd95;
        W0[ 6] =  16'sd130;  W0[ 7] =  16'sd160;  W0[ 8] =  16'sd180;
        W0[ 9] =  16'sd190;  W0[10] =  16'sd170;  W0[11] =  16'sd130;
        W0[12] =  16'sd80;   W0[13] =  16'sd30;   W0[14] = -16'sd10;
        W0[15] = -16'sd40;   W0[16] = -16'sd55;   W0[17] = -16'sd50;
        W0[18] = -16'sd35;   W0[19] = -16'sd20;   W0[20] = -16'sd10;
        W0[21] = -16'sd4;    W0[22] =  16'sd0;    W0[23] =  16'sd0;
        W0[24] =  16'sd0;    W0[25] =  16'sd0;    W0[26] =  16'sd0;
        W0[27] =  16'sd0;    W0[28] =  16'sd0;    W0[29] =  16'sd0;
        W0[30] =  16'sd0;    W0[31] =  16'sd0;

        W1[ 0] = -16'sd5;    W1[ 1] = -16'sd15;   W1[ 2] = -16'sd30;
        W1[ 3] = -16'sd55;   W1[ 4] = -16'sd80;   W1[ 5] = -16'sd100;
        W1[ 6] = -16'sd90;   W1[ 7] = -16'sd50;   W1[ 8] =  16'sd20;
        W1[ 9] =  16'sd100;  W1[10] =  16'sd160;  W1[11] =  16'sd180;
        W1[12] =  16'sd160;  W1[13] =  16'sd110;  W1[14] =  16'sd60;
        W1[15] =  16'sd20;   W1[16] = -16'sd10;   W1[17] = -16'sd30;
        W1[18] = -16'sd35;   W1[19] = -16'sd25;   W1[20] = -16'sd15;
        W1[21] = -16'sd5;    W1[22] =  16'sd0;    W1[23] =  16'sd0;
        W1[24] =  16'sd0;    W1[25] =  16'sd0;    W1[26] =  16'sd0;
        W1[27] =  16'sd0;    W1[28] =  16'sd0;    W1[29] =  16'sd0;
        W1[30] =  16'sd0;    W1[31] =  16'sd0;

        W2[ 0] =  16'sd3;    W2[ 1] =  16'sd10;   W2[ 2] =  16'sd15;
        W2[ 3] =  16'sd10;   W2[ 4] = -16'sd5;    W2[ 5] = -16'sd30;
        W2[ 6] = -16'sd50;   W2[ 7] = -16'sd40;   W2[ 8] = -16'sd10;
        W2[ 9] =  16'sd30;   W2[10] =  16'sd50;   W2[11] =  16'sd40;
        W2[12] =  16'sd10;   W2[13] = -16'sd30;   W2[14] = -16'sd70;
        W2[15] = -16'sd110;  W2[16] = -16'sd130;  W2[17] = -16'sd120;
        W2[18] = -16'sd90;   W2[19] = -16'sd50;   W2[20] = -16'sd20;
        W2[21] =  16'sd0;    W2[22] =  16'sd5;    W2[23] =  16'sd5;
        W2[24] =  16'sd3;    W2[25] =  16'sd0;    W2[26] =  16'sd0;
        W2[27] =  16'sd0;    W2[28] =  16'sd0;    W2[29] =  16'sd0;
        W2[30] =  16'sd0;    W2[31] =  16'sd0;
    end

    reg signed [ACC_WIDTH-1:0] acc0, acc1, acc2;
    reg [1:0] cur_channel;
    reg [DATA_WIDTH-1:0] cur_amplitude;
    reg       accumulating;

    reg signed [DATA_WIDTH:0] centered;
    reg signed [COEFF_WIDTH+DATA_WIDTH:0] prod0, prod1, prod2;
    reg signed [ACC_WIDTH-1:0] total0, total1, total2;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            acc0          <= 0;
            acc1          <= 0;
            acc2          <= 0;
            cur_channel   <= 0;
            cur_amplitude <= 0;
            accumulating  <= 1'b0;
            feat_1        <= 0;
            feat_2        <= 0;
            feat_3        <= 0;
            feat_channel  <= 0;
            feat_amplitude <= 0;
            feat_valid    <= 1'b0;
        end else begin
            feat_valid <= 1'b0;

            if (wf_valid) begin

                centered = $signed(wf_sample_in) - $signed(mean_wf[wf_sample_idx]);

                prod0 = centered * $signed(W0[wf_sample_idx]);
                prod1 = centered * $signed(W1[wf_sample_idx]);
                prod2 = centered * $signed(W2[wf_sample_idx]);

                if (wf_sample_idx == 5'd0) begin
                    total0 = {{(ACC_WIDTH-COEFF_WIDTH-DATA_WIDTH-1){prod0[COEFF_WIDTH+DATA_WIDTH]}}, prod0};
                    total1 = {{(ACC_WIDTH-COEFF_WIDTH-DATA_WIDTH-1){prod1[COEFF_WIDTH+DATA_WIDTH]}}, prod1};
                    total2 = {{(ACC_WIDTH-COEFF_WIDTH-DATA_WIDTH-1){prod2[COEFF_WIDTH+DATA_WIDTH]}}, prod2};
                    acc0 <= total0;
                    acc1 <= total1;
                    acc2 <= total2;
                    cur_channel   <= wf_channel;
                    cur_amplitude <= wf_amplitude;
                end else begin
                    total0 = acc0 + {{(ACC_WIDTH-COEFF_WIDTH-DATA_WIDTH-1){prod0[COEFF_WIDTH+DATA_WIDTH]}}, prod0};
                    total1 = acc1 + {{(ACC_WIDTH-COEFF_WIDTH-DATA_WIDTH-1){prod1[COEFF_WIDTH+DATA_WIDTH]}}, prod1};
                    total2 = acc2 + {{(ACC_WIDTH-COEFF_WIDTH-DATA_WIDTH-1){prod2[COEFF_WIDTH+DATA_WIDTH]}}, prod2};
                    acc0 <= total0;
                    acc1 <= total1;
                    acc2 <= total2;
                end

                if (wf_last) begin

                    feat_1 <= total0[25:10];
                    feat_2 <= total1[25:10];
                    feat_3 <= total2[25:10];
                    feat_channel  <= cur_channel;
                    feat_amplitude <= cur_amplitude;
                    feat_valid    <= 1'b1;
                end
            end
        end
    end

endmodule
