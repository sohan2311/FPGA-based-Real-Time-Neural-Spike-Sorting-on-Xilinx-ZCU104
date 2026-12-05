`timescale 1ns / 1ps

module bar_chart (
    input  wire        clk_pixel,
    input  wire        rst_n,
    input  wire [11:0] pixel_x,
    input  wire [11:0] pixel_y,

    input  wire [7:0]  rate_u1,
    input  wire [7:0]  rate_u2,
    input  wire [7:0]  rate_u3,

    output reg  [23:0] rgb_out,
    output reg         hit
);

    localparam X_MIN    = 12'd30;
    localparam X_MAX    = 12'd610;
    localparam Y_MIN    = 12'd405;
    localparam Y_MAX    = 12'd685;
    localparam BASE_Y   = 12'd650;

    localparam U1_X_MIN = 12'd90;
    localparam U1_X_MAX = 12'd180;

    localparam U2_X_MIN = 12'd230;
    localparam U2_X_MAX = 12'd320;

    localparam U3_X_MIN = 12'd370;
    localparam U3_X_MAX = 12'd460;

    localparam POP_X_MIN= 12'd500;
    localparam POP_X_MAX= 12'd570;

    localparam [23:0] COLOR_BG     = 24'h0E1626;
    localparam [23:0] COLOR_GRID   = 24'h162438;
    localparam [23:0] COLOR_AXIS   = 24'h25436A;
    localparam [23:0] COLOR_U1_HI  = 24'h60F8FF;
    localparam [23:0] COLOR_U1_LO  = 24'h0088AA;
    localparam [23:0] COLOR_U2_HI  = 24'hFFA0A8;
    localparam [23:0] COLOR_U2_LO  = 24'hAA2030;
    localparam [23:0] COLOR_U3_HI  = 24'h80FFB0;
    localparam [23:0] COLOR_U3_LO  = 24'h108840;
    localparam [23:0] COLOR_POP_HI = 24'hFFD880;
    localparam [23:0] COLOR_POP_LO = 24'hAA7810;
    localparam [23:0] COLOR_WHITE  = 24'hFFFFFF;

    wire [10:0] sum_rates = {3'd0, rate_u1} + {3'd0, rate_u2} + {3'd0, rate_u3};
    wire [10:0] pop_rate  = sum_rates / 11'd3;
    wire [11:0] h_u1  = (rate_u1 > 8'd25) ? 12'd200 : (rate_u1 * 12'd8);
    wire [11:0] h_u2  = (rate_u2 > 8'd25) ? 12'd200 : (rate_u2 * 12'd8);
    wire [11:0] h_u3  = (rate_u3 > 8'd25) ? 12'd200 : (rate_u3 * 12'd8);
    wire [11:0] h_pop = (pop_rate > 11'd25) ? 12'd200 : (pop_rate[7:0] * 12'd8);

    wire [11:0] top_u1  = BASE_Y - h_u1;
    wire [11:0] top_u2  = BASE_Y - h_u2;
    wire [11:0] top_u3  = BASE_Y - h_u3;
    wire [11:0] top_pop = BASE_Y - h_pop;

    wire in_panel = (pixel_x >= X_MIN && pixel_x <= X_MAX && pixel_y >= Y_MIN && pixel_y <= Y_MAX);
    wire is_axis  = (pixel_y == BASE_Y) || (pixel_x == X_MIN + 40);

    wire is_grid  = (pixel_y == BASE_Y - 50) || (pixel_y == BASE_Y - 100) ||
                    (pixel_y == BASE_Y - 150) || (pixel_y == BASE_Y - 200);

    wire in_u1  = (pixel_x >= U1_X_MIN && pixel_x <= U1_X_MAX && pixel_y >= top_u1 && pixel_y <= BASE_Y);
    wire in_u2  = (pixel_x >= U2_X_MIN && pixel_x <= U2_X_MAX && pixel_y >= top_u2 && pixel_y <= BASE_Y);
    wire in_u3  = (pixel_x >= U3_X_MIN && pixel_x <= U3_X_MAX && pixel_y >= top_u3 && pixel_y <= BASE_Y);
    wire in_pop = (pixel_x >= POP_X_MIN && pixel_x <= POP_X_MAX && pixel_y >= top_pop && pixel_y <= BASE_Y);

    wire rim_u1  = in_u1  && (pixel_y == top_u1  || pixel_x == U1_X_MIN || pixel_x == U1_X_MAX);
    wire rim_u2  = in_u2  && (pixel_y == top_u2  || pixel_x == U2_X_MIN || pixel_x == U2_X_MAX);
    wire rim_u3  = in_u3  && (pixel_y == top_u3  || pixel_x == U3_X_MIN || pixel_x == U3_X_MAX);
    wire rim_pop = in_pop && (pixel_y == top_pop || pixel_x == POP_X_MIN || pixel_x == POP_X_MAX);

    always @(*) begin
        if (!in_panel) begin
            rgb_out = 24'd0;
            hit     = 1'b0;
        end else begin
            hit = 1'b1;
            if (rim_u1 || rim_u2 || rim_u3 || rim_pop) begin
                rgb_out = COLOR_WHITE;
            end else if (in_u1) begin
                rgb_out = (pixel_y < top_u1 + 25) ? COLOR_U1_HI : COLOR_U1_LO;
            end else if (in_u2) begin
                rgb_out = (pixel_y < top_u2 + 25) ? COLOR_U2_HI : COLOR_U2_LO;
            end else if (in_u3) begin
                rgb_out = (pixel_y < top_u3 + 25) ? COLOR_U3_HI : COLOR_U3_LO;
            end else if (in_pop) begin
                rgb_out = (pixel_y < top_pop + 25) ? COLOR_POP_HI : COLOR_POP_LO;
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
