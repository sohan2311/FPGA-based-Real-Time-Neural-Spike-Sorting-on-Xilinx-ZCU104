`timescale 1ns / 1ps

module color_palette;

    localparam [23:0] COLOR_BG_DEEP     = 24'h080C16;
    localparam [23:0] COLOR_BG_PANEL    = 24'h101827;
    localparam [23:0] COLOR_BG_PANEL_HI = 24'h162238;
    localparam [23:0] COLOR_BORDER      = 24'h1F3354;
    localparam [23:0] COLOR_BORDER_CYAN = 24'h00D4FF;
    localparam [23:0] COLOR_GRID        = 24'h152238;

    localparam [23:0] COLOR_CYAN        = 24'h00F0FF;
    localparam [23:0] COLOR_NEON_GREEN  = 24'h00FF87;
    localparam [23:0] COLOR_MAGENTA     = 24'hFF007F;
    localparam [23:0] COLOR_AMBER       = 24'hFFB703;
    localparam [23:0] COLOR_CORAL       = 24'hFB8500;
    localparam [23:0] COLOR_PURPLE      = 24'hA06CD5;
    localparam [23:0] COLOR_WHITE       = 24'hFFFFFF;
    localparam [23:0] COLOR_SILVER      = 24'hA0AEC0;
    localparam [23:0] COLOR_MUTED       = 24'h64748B;

    localparam [23:0] COLOR_CH0         = 24'h00FF87;
    localparam [23:0] COLOR_CH1         = 24'h00E5FF;
    localparam [23:0] COLOR_CH2         = 24'hFFD166;
    localparam [23:0] COLOR_CH3         = 24'hFF2A85;

    localparam [23:0] COLOR_UNIT1       = 24'h00F0FF;
    localparam [23:0] COLOR_UNIT2       = 24'hFF5376;
    localparam [23:0] COLOR_UNIT3       = 24'h00FF9F;

    localparam [23:0] COLOR_STATUS_OK   = 24'h00FF66;
    localparam [23:0] COLOR_STATUS_WARN = 24'hFFBE0B;
endmodule
