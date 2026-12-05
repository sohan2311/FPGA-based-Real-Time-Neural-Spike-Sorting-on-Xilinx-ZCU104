`timescale 1ns / 1ps

module hdmi_transmitter (
    input  wire        pixel_clk,
    input  wire        serial_clk,
    input  wire        rst_n,

    input  wire [7:0]  red_in,
    input  wire [7:0]  green_in,
    input  wire [7:0]  blue_in,
    input  wire        h_sync,
    input  wire        v_sync,
    input  wire        active_video,

    output wire        hdmi_tx_en,
    input  wire        hdmi_tx_hpd,

    output wire        hdmi_tx_clk_p,
    output wire        hdmi_tx_clk_n,
    output wire [2:0]  hdmi_tx_d_p,
    output wire [2:0]  hdmi_tx_d_n,

    output reg  [3:0]  vga_r,
    output reg  [3:0]  vga_g,
    output reg  [3:0]  vga_b,
    output reg         vga_hsync,
    output reg         vga_vsync
);

    assign hdmi_tx_en = 1'b1;

    wire [9:0] tmds_red;
    wire [9:0] tmds_green;
    wire [9:0] tmds_blue;
    wire [9:0] tmds_clk_sym = 10'b1111100000;

    tmds_encoder u_tmds_b (
        .clk      (pixel_clk),
        .rst_n    (rst_n),
        .data_in  (blue_in),
        .ctrl_in  ({v_sync, h_sync}),
        .de       (active_video),
        .tmds_out (tmds_blue)
    );

    tmds_encoder u_tmds_g (
        .clk      (pixel_clk),
        .rst_n    (rst_n),
        .data_in  (green_in),
        .ctrl_in  (2'b00),
        .de       (active_video),
        .tmds_out (tmds_green)
    );

    tmds_encoder u_tmds_r (
        .clk      (pixel_clk),
        .rst_n    (rst_n),
        .data_in  (red_in),
        .ctrl_in  (2'b00),
        .de       (active_video),
        .tmds_out (tmds_red)
    );

    reg [9:0] shift_r, shift_g, shift_b, shift_c;
    reg [2:0] mod5_cnt;

    always @(posedge serial_clk or negedge rst_n) begin
        if (!rst_n) begin
            mod5_cnt <= 3'd0;
            shift_r  <= 10'd0;
            shift_g  <= 10'd0;
            shift_b  <= 10'd0;
            shift_c  <= 10'd0;
        end else begin
            if (mod5_cnt == 3'd4) begin
                mod5_cnt <= 3'd0;
                shift_r  <= tmds_red;
                shift_g  <= tmds_green;
                shift_b  <= tmds_blue;
                shift_c  <= tmds_clk_sym;
            end else begin
                mod5_cnt <= mod5_cnt + 1'b1;
                shift_r  <= {2'b00, shift_r[9:2]};
                shift_g  <= {2'b00, shift_g[9:2]};
                shift_b  <= {2'b00, shift_b[9:2]};
                shift_c  <= {2'b00, shift_c[9:2]};
            end
        end
    end

    wire bit_r, bit_g, bit_b, bit_c;

    ODDRE1 #(
        .IS_C_INVERTED  (1'b0),
        .IS_D1_INVERTED (1'b0),
        .IS_D2_INVERTED (1'b0),
        .SRVAL          (1'b0)
    ) u_oddre_r (
        .Q  (bit_r),
        .C  (serial_clk),
        .D1 (shift_r[0]),
        .D2 (shift_r[1]),
        .SR (~rst_n)
    );

    ODDRE1 #(
        .IS_C_INVERTED  (1'b0),
        .IS_D1_INVERTED (1'b0),
        .IS_D2_INVERTED (1'b0),
        .SRVAL          (1'b0)
    ) u_oddre_g (
        .Q  (bit_g),
        .C  (serial_clk),
        .D1 (shift_g[0]),
        .D2 (shift_g[1]),
        .SR (~rst_n)
    );

    ODDRE1 #(
        .IS_C_INVERTED  (1'b0),
        .IS_D1_INVERTED (1'b0),
        .IS_D2_INVERTED (1'b0),
        .SRVAL          (1'b0)
    ) u_oddre_b (
        .Q  (bit_b),
        .C  (serial_clk),
        .D1 (shift_b[0]),
        .D2 (shift_b[1]),
        .SR (~rst_n)
    );

    ODDRE1 #(
        .IS_C_INVERTED  (1'b0),
        .IS_D1_INVERTED (1'b0),
        .IS_D2_INVERTED (1'b0),
        .SRVAL          (1'b0)
    ) u_oddre_c (
        .Q  (bit_c),
        .C  (serial_clk),
        .D1 (shift_c[0]),
        .D2 (shift_c[1]),
        .SR (~rst_n)
    );

    OBUFDS u_obuf_clk (.I(bit_c), .O(hdmi_tx_clk_p), .OB(hdmi_tx_clk_n));
    OBUFDS u_obuf_d0  (.I(bit_b), .O(hdmi_tx_d_p[0]), .OB(hdmi_tx_d_n[0]));
    OBUFDS u_obuf_d1  (.I(bit_g), .O(hdmi_tx_d_p[1]), .OB(hdmi_tx_d_n[1]));
    OBUFDS u_obuf_d2  (.I(bit_r), .O(hdmi_tx_d_p[2]), .OB(hdmi_tx_d_n[2]));

    always @(posedge pixel_clk or negedge rst_n) begin
        if (!rst_n) begin
            vga_r     <= 4'd0;
            vga_g     <= 4'd0;
            vga_b     <= 4'd0;
            vga_hsync <= 1'b0;
            vga_vsync <= 1'b0;
        end else begin
            vga_hsync <= h_sync;
            vga_vsync <= v_sync;
            if (active_video) begin
                vga_r <= red_in[7:4];
                vga_g <= green_in[7:4];
                vga_b <= blue_in[7:4];
            end else begin
                vga_r <= 4'd0;
                vga_g <= 4'd0;
                vga_b <= 4'd0;
            end
        end
    end

endmodule
