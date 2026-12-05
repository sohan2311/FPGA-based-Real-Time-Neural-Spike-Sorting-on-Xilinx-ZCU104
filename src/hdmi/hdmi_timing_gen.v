`timescale 1ns / 1ps

module hdmi_timing_gen (
    input  wire        pixel_clk,
    input  wire        rst_n,
    output reg         h_sync,
    output reg         v_sync,
    output reg         active_video,
    output reg  [11:0] pixel_x,
    output reg  [11:0] pixel_y
);

    localparam H_ACTIVE = 12'd1280;
    localparam H_FRONT  = 12'd110;
    localparam H_SYNC   = 12'd40;
    localparam H_BACK   = 12'd220;
    localparam H_TOTAL  = H_ACTIVE + H_FRONT + H_SYNC + H_BACK;

    localparam V_ACTIVE = 12'd720;
    localparam V_FRONT  = 12'd5;
    localparam V_SYNC   = 12'd5;
    localparam V_BACK   = 12'd20;
    localparam V_TOTAL  = V_ACTIVE + V_FRONT + V_SYNC + V_BACK;

    reg [11:0] h_cnt;
    reg [11:0] v_cnt;

    always @(posedge pixel_clk or negedge rst_n) begin
        if (!rst_n) begin
            h_cnt        <= 12'd0;
            v_cnt        <= 12'd0;
            h_sync       <= 1'b0;
            v_sync       <= 1'b0;
            active_video <= 1'b0;
            pixel_x      <= 12'd0;
            pixel_y      <= 12'd0;
        end else begin

            if (h_cnt == H_TOTAL - 1) begin
                h_cnt <= 12'd0;

                if (v_cnt == V_TOTAL - 1) begin
                    v_cnt <= 12'd0;
                end else begin
                    v_cnt <= v_cnt + 1'b1;
                end
            end else begin
                h_cnt <= h_cnt + 1'b1;
            end

            if (h_cnt < H_ACTIVE && v_cnt < V_ACTIVE) begin
                active_video <= 1'b1;
                pixel_x      <= h_cnt;
                pixel_y      <= v_cnt;
            end else begin
                active_video <= 1'b0;
                pixel_x      <= 12'd0;
                pixel_y      <= 12'd0;
            end

            h_sync <= (h_cnt >= H_ACTIVE + H_FRONT) && (h_cnt < H_ACTIVE + H_FRONT + H_SYNC);
            v_sync <= (v_cnt >= V_ACTIVE + V_FRONT) && (v_cnt < V_ACTIVE + V_FRONT + V_SYNC);
        end
    end

endmodule
