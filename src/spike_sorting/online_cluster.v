`timescale 1ns / 1ps

module online_cluster #(
    parameter FEAT_WIDTH    = 16,
    parameter NUM_CLUSTERS  = 3,
    parameter DATA_WIDTH    = 16,
    parameter ALPHA_SHIFT   = 4,
    parameter SPAWN_THRESH  = 32'd2500
)(
    input  wire                         clk,
    input  wire                         rst_n,

    input  wire signed [FEAT_WIDTH-1:0] feat_1,
    input  wire signed [FEAT_WIDTH-1:0] feat_2,
    input  wire signed [FEAT_WIDTH-1:0] feat_3,
    input  wire [1:0]                   feat_channel,
    input  wire [DATA_WIDTH-1:0]        feat_amplitude,
    input  wire                         feat_valid,

    output reg                          cluster_valid,
    output reg  [1:0]                   cluster_channel,
    output reg  [1:0]                   cluster_id,
    output reg  [31:0]                  cluster_distance,
    output reg  signed [FEAT_WIDTH-1:0] feat_1_out,
    output reg  signed [FEAT_WIDTH-1:0] feat_2_out,
    output reg  signed [FEAT_WIDTH-1:0] feat_3_out,
    output reg  [DATA_WIDTH-1:0]        amplitude_out,

    output reg  [31:0]                  count_unit1,
    output reg  [31:0]                  count_unit2,
    output reg  [31:0]                  count_unit3
);

    reg signed [FEAT_WIDTH-1:0] centroid_f1 [0:NUM_CLUSTERS-1];
    reg signed [FEAT_WIDTH-1:0] centroid_f2 [0:NUM_CLUSTERS-1];
    reg signed [FEAT_WIDTH-1:0] centroid_f3 [0:NUM_CLUSTERS-1];

    wire signed [FEAT_WIDTH:0] s_u0_f1 = $signed({feat_1[FEAT_WIDTH-1], feat_1}) - $signed({centroid_f1[0][FEAT_WIDTH-1], centroid_f1[0]});
    wire signed [FEAT_WIDTH:0] s_u0_f2 = $signed({feat_2[FEAT_WIDTH-1], feat_2}) - $signed({centroid_f2[0][FEAT_WIDTH-1], centroid_f2[0]});
    wire signed [FEAT_WIDTH:0] s_u0_f3 = $signed({feat_3[FEAT_WIDTH-1], feat_3}) - $signed({centroid_f3[0][FEAT_WIDTH-1], centroid_f3[0]});
    wire [31:0] diff_u0_f1 = s_u0_f1[FEAT_WIDTH] ? (-s_u0_f1) : s_u0_f1;
    wire [31:0] diff_u0_f2 = s_u0_f2[FEAT_WIDTH] ? (-s_u0_f2) : s_u0_f2;
    wire [31:0] diff_u0_f3 = s_u0_f3[FEAT_WIDTH] ? (-s_u0_f3) : s_u0_f3;
    wire [31:0] dist_0 = diff_u0_f1 + diff_u0_f2 + diff_u0_f3;

    wire signed [FEAT_WIDTH:0] s_u1_f1 = $signed({feat_1[FEAT_WIDTH-1], feat_1}) - $signed({centroid_f1[1][FEAT_WIDTH-1], centroid_f1[1]});
    wire signed [FEAT_WIDTH:0] s_u1_f2 = $signed({feat_2[FEAT_WIDTH-1], feat_2}) - $signed({centroid_f2[1][FEAT_WIDTH-1], centroid_f2[1]});
    wire signed [FEAT_WIDTH:0] s_u1_f3 = $signed({feat_3[FEAT_WIDTH-1], feat_3}) - $signed({centroid_f3[1][FEAT_WIDTH-1], centroid_f3[1]});
    wire [31:0] diff_u1_f1 = s_u1_f1[FEAT_WIDTH] ? (-s_u1_f1) : s_u1_f1;
    wire [31:0] diff_u1_f2 = s_u1_f2[FEAT_WIDTH] ? (-s_u1_f2) : s_u1_f2;
    wire [31:0] diff_u1_f3 = s_u1_f3[FEAT_WIDTH] ? (-s_u1_f3) : s_u1_f3;
    wire [31:0] dist_1 = diff_u1_f1 + diff_u1_f2 + diff_u1_f3;

    wire signed [FEAT_WIDTH:0] s_u2_f1 = $signed({feat_1[FEAT_WIDTH-1], feat_1}) - $signed({centroid_f1[2][FEAT_WIDTH-1], centroid_f1[2]});
    wire signed [FEAT_WIDTH:0] s_u2_f2 = $signed({feat_2[FEAT_WIDTH-1], feat_2}) - $signed({centroid_f2[2][FEAT_WIDTH-1], centroid_f2[2]});
    wire signed [FEAT_WIDTH:0] s_u2_f3 = $signed({feat_3[FEAT_WIDTH-1], feat_3}) - $signed({centroid_f3[2][FEAT_WIDTH-1], centroid_f3[2]});
    wire [31:0] diff_u2_f1 = s_u2_f1[FEAT_WIDTH] ? (-s_u2_f1) : s_u2_f1;
    wire [31:0] diff_u2_f2 = s_u2_f2[FEAT_WIDTH] ? (-s_u2_f2) : s_u2_f2;
    wire [31:0] diff_u2_f3 = s_u2_f3[FEAT_WIDTH] ? (-s_u2_f3) : s_u2_f3;
    wire [31:0] dist_2 = diff_u2_f1 + diff_u2_f2 + diff_u2_f3;

    reg [1:0]  min_id;
    reg [31:0] min_dist;

    always @(*) begin
        if (dist_0 <= dist_1 && dist_0 <= dist_2) begin
            min_id   = 2'd0;
            min_dist = dist_0;
        end else if (dist_1 <= dist_0 && dist_1 <= dist_2) begin
            min_id   = 2'd1;
            min_dist = dist_1;
        end else begin
            min_id   = 2'd2;
            min_dist = dist_2;
        end
    end

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            cluster_valid    <= 1'b0;
            cluster_channel  <= 2'b00;
            cluster_id       <= 2'b00;
            cluster_distance <= 32'd0;
            feat_1_out       <= {FEAT_WIDTH{1'b0}};
            feat_2_out       <= {FEAT_WIDTH{1'b0}};
            feat_3_out       <= {FEAT_WIDTH{1'b0}};
            amplitude_out    <= {DATA_WIDTH{1'b0}};
            count_unit1      <= 32'd0;
            count_unit2      <= 32'd0;
            count_unit3      <= 32'd0;

            centroid_f1[0]   <= -16'sd760;
            centroid_f2[0]   <= -16'sd250;
            centroid_f3[0]   <= -16'sd1396;

            centroid_f1[1]   <=  16'sd89;
            centroid_f2[1]   <=  16'sd2270;
            centroid_f3[1]   <= -16'sd1033;

            centroid_f1[2]   <=  16'sd672;
            centroid_f2[2]   <= -16'sd2021;
            centroid_f3[2]   <=  16'sd2430;
        end else begin
            cluster_valid <= 1'b0;

            if (feat_valid) begin
                cluster_valid    <= 1'b1;
                cluster_channel  <= feat_channel;
                cluster_id       <= min_id;
                cluster_distance <= min_dist;
                feat_1_out       <= feat_1;
                feat_2_out       <= feat_2;
                feat_3_out       <= feat_3;
                amplitude_out    <= feat_amplitude;

                case (min_id)
                    2'd0: count_unit1 <= count_unit1 + 1'b1;
                    2'd1: count_unit2 <= count_unit2 + 1'b1;
                    2'd2: count_unit3 <= count_unit3 + 1'b1;
                endcase

                centroid_f1[min_id] <= centroid_f1[min_id] + ((feat_1 - centroid_f1[min_id]) >>> ALPHA_SHIFT);
                centroid_f2[min_id] <= centroid_f2[min_id] + ((feat_2 - centroid_f2[min_id]) >>> ALPHA_SHIFT);
                centroid_f3[min_id] <= centroid_f3[min_id] + ((feat_3 - centroid_f3[min_id]) >>> ALPHA_SHIFT);
            end
        end
    end

endmodule
