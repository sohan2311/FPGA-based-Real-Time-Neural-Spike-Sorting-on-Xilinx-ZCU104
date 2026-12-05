`timescale 1ns / 1ps

module telemetry_hud (
    input  wire        clk_pixel,
    input  wire        rst_n,
    input  wire [11:0] pixel_x,
    input  wire [11:0] pixel_y,

    input  wire [31:0] total_spikes,
    input  wire [15:0] latency_clk_cycles,
    input  wire [3:0]  event_counter,

    output reg  [23:0] rgb_out,
    output reg         hit
);

    localparam X_MIN = 12'd670;
    localparam X_MAX = 12'd1250;
    localparam Y_MIN = 12'd405;
    localparam Y_MAX = 12'd685;

    localparam [23:0] COLOR_BG     = 24'h0E1626;
    localparam [23:0] COLOR_CARD   = 24'h142036;
    localparam [23:0] COLOR_BORDER = 24'h223A5E;
    localparam [23:0] COLOR_CYAN   = 24'h00F0FF;
    localparam [23:0] COLOR_GREEN  = 24'h00FF87;
    localparam [23:0] COLOR_AMBER  = 24'hFFB703;
    localparam [23:0] COLOR_WHITE  = 24'hFFFFFF;
    localparam [23:0] COLOR_PINK   = 24'hFF2A85;

    reg [24:0] pulse_counter;
    always @(posedge clk_pixel or negedge rst_n) begin
        if (!rst_n) pulse_counter <= 25'd0;
        else pulse_counter <= pulse_counter + 1'b1;
    end
    wire beacon_on = pulse_counter[24];

    wire in_panel = (pixel_x >= X_MIN && pixel_x <= X_MAX && pixel_y >= Y_MIN && pixel_y <= Y_MAX);

    wire [11:0] beacon_dx = (pixel_x > 12'd710) ? (pixel_x - 12'd710) : (12'd710 - pixel_x);
    wire [11:0] beacon_dy = (pixel_y > 12'd445) ? (pixel_y - 12'd445) : (12'd445 - pixel_y);
    wire [23:0] beacon_r2 = beacon_dx * beacon_dx + beacon_dy * beacon_dy;
    wire is_beacon = (beacon_r2 <= 24'd64);

    wire card1 = (pixel_x >= 12'd700 && pixel_x <= 12'd950 && pixel_y >= 12'd480 && pixel_y <= 12'd560);
    wire card1_border = card1 && (pixel_x == 12'd700 || pixel_x == 12'd950 || pixel_y == 12'd480 || pixel_y == 12'd560);

    wire card2 = (pixel_x >= 12'd970 && pixel_x <= 12'd1220 && pixel_y >= 12'd480 && pixel_y <= 12'd560);
    wire card2_border = card2 && (pixel_x == 12'd970 || pixel_x == 12'd1220 || pixel_y == 12'd480 || pixel_y == 12'd560);

    wire card3 = (pixel_x >= 12'd700 && pixel_x <= 12'd1220 && pixel_y >= 12'd580 && pixel_y <= 12'd660);
    wire card3_border = card3 && (pixel_x == 12'd700 || pixel_x == 12'd1220 || pixel_y == 12'd580 || pixel_y == 12'd660);

    wire led0 = (pixel_x >= 12'd1130 && pixel_x <= 12'd1145 && pixel_y >= 12'd520 && pixel_y <= 12'd535);
    wire led1 = (pixel_x >= 12'd1150 && pixel_x <= 12'd1165 && pixel_y >= 12'd520 && pixel_y <= 12'd535);
    wire led2 = (pixel_x >= 12'd1170 && pixel_x <= 12'd1185 && pixel_y >= 12'd520 && pixel_y <= 12'd535);
    wire led3 = (pixel_x >= 12'd1190 && pixel_x <= 12'd1205 && pixel_y >= 12'd520 && pixel_y <= 12'd535);

    always @(*) begin
        if (!in_panel) begin
            rgb_out = 24'd0;
            hit     = 1'b0;
        end else begin
            hit = 1'b1;
            if (is_beacon) begin
                rgb_out = beacon_on ? COLOR_GREEN : 24'h005520;
            end else if (led0 && event_counter[0]) begin
                rgb_out = COLOR_CYAN;
            end else if (led1 && event_counter[1]) begin
                rgb_out = COLOR_GREEN;
            end else if (led2 && event_counter[2]) begin
                rgb_out = COLOR_AMBER;
            end else if (led3 && event_counter[3]) begin
                rgb_out = COLOR_PINK;
            end else if (card1_border || card2_border) begin
                rgb_out = COLOR_CYAN;
            end else if (card3_border) begin
                rgb_out = COLOR_BORDER;
            end else if (card1 || card2 || card3) begin
                rgb_out = COLOR_CARD;
            end else begin
                rgb_out = COLOR_BG;
            end
        end
    end

endmodule
