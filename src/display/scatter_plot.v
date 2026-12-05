`timescale 1ns / 1ps

module scatter_plot (
    input  wire        clk_pixel,
    input  wire        clk_proc,
    input  wire        rst_n,
    input  wire [11:0] pixel_x,
    input  wire [11:0] pixel_y,

    input  wire        cluster_valid,
    input  wire [1:0]  cluster_id,
    input  wire signed [15:0] feat_1,
    input  wire signed [15:0] feat_2,

    output reg  [23:0] rgb_out,
    output reg         hit
);

    localparam X_MIN = 12'd670;
    localparam X_MAX = 12'd1250;
    localparam Y_MIN = 12'd55;
    localparam Y_MAX = 12'd365;
    localparam X_CTR = 12'd960;
    localparam Y_CTR = 12'd210;

    localparam [23:0] COLOR_BG    = 24'h0E1626;
    localparam [23:0] COLOR_GRID  = 24'h162438;
    localparam [23:0] COLOR_AXIS  = 24'h25436A;
    localparam [23:0] COLOR_U1    = 24'h00F0FF;
    localparam [23:0] COLOR_U2    = 24'hFF4757;
    localparam [23:0] COLOR_U3    = 24'h2ED573;
    localparam [23:0] COLOR_WHITE = 24'hFFFFFF;

    reg [11:0] pt_x [0:127];
    reg [11:0] pt_y [0:127];
    reg [1:0]  pt_unit [0:127];
    reg [6:0]  wr_idx;

    wire signed [12:0] dx = $signed({feat_1[15], feat_1[15:4]});
    wire signed [12:0] dy = $signed({feat_2[15], feat_2[15:4]});
    wire signed [12:0] raw_x = $signed({1'b0, X_CTR}) + dx;
    wire signed [12:0] raw_y = $signed({1'b0, Y_CTR}) - dy;

    wire [11:0] clamped_x = (raw_x < $signed({1'b0, X_MIN + 12'd10})) ? (X_MIN + 12'd10) :
                            (raw_x > $signed({1'b0, X_MAX - 12'd10})) ? (X_MAX - 12'd10) : raw_x[11:0];
    wire [11:0] clamped_y = (raw_y < $signed({1'b0, Y_MIN + 12'd10})) ? (Y_MIN + 12'd10) :
                            (raw_y > $signed({1'b0, Y_MAX - 12'd10})) ? (Y_MAX - 12'd10) : raw_y[11:0];

    integer k;
    initial begin
        for (k = 0; k < 128; k = k + 1) begin
            pt_x[k] = 12'd0;
            pt_y[k] = 12'd0;
            pt_unit[k] = 2'd0;
        end
    end

    always @(posedge clk_proc or negedge rst_n) begin
        if (!rst_n) begin
            wr_idx <= 7'd0;
        end else if (cluster_valid) begin
            pt_x[wr_idx]    <= clamped_x;
            pt_y[wr_idx]    <= clamped_y;
            pt_unit[wr_idx] <= cluster_id;
            wr_idx          <= wr_idx + 1'b1;
        end
    end

    wire in_panel = (pixel_x >= X_MIN && pixel_x <= X_MAX && pixel_y >= Y_MIN && pixel_y <= Y_MAX);
    wire is_axis  = (pixel_x == X_CTR) || (pixel_y == Y_CTR);
    wire is_grid  = ((pixel_x - X_MIN) % 50 == 0) || ((pixel_y - Y_MIN) % 50 == 0);

    reg [1:0] hit_unit;
    reg       dot_center;
    reg       dot_halo;
    integer i;

    always @(*) begin
        dot_center = 1'b0;
        dot_halo   = 1'b0;
        hit_unit   = 2'd0;

        if (in_panel) begin
            for (i = 0; i < 128; i = i + 1) begin
                if (pt_x[i] != 12'd0) begin

                    if (pixel_x == pt_x[i] && pixel_y == pt_y[i]) begin
                        dot_center = 1'b1;
                        hit_unit   = pt_unit[i];
                    end

                    else if ((pixel_x >= pt_x[i] - 1'b1 && pixel_x <= pt_x[i] + 1'b1) &&
                             (pixel_y >= pt_y[i] - 1'b1 && pixel_y <= pt_y[i] + 1'b1)) begin
                        dot_halo = 1'b1;
                        hit_unit = pt_unit[i];
                    end
                end
            end
        end
    end

    always @(*) begin
        if (!in_panel) begin
            rgb_out = 24'd0;
            hit     = 1'b0;
        end else begin
            hit = 1'b1;
            if (dot_center) begin
                rgb_out = COLOR_WHITE;
            end else if (dot_halo) begin
                case (hit_unit)
                    2'd0: rgb_out = COLOR_U1;
                    2'd1: rgb_out = COLOR_U2;
                    2'd2: rgb_out = COLOR_U3;
                    default: rgb_out = COLOR_U1;
                endcase
            end else if (is_axis) begin
                rgb_out = COLOR_AXIS;
            end else if (is_grid) begin
                rgb_out = COLOR_GRID;
            end else begin
                rgb_out = COLOR_BG;
            end
        end
    end

endmodule
