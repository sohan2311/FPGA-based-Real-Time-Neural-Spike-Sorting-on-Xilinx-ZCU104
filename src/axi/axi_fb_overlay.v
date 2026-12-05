`timescale 1ns / 1ps

module axi_fb_overlay #(
    parameter integer H_ACTIVE = 1280,
    parameter integer V_ACTIVE = 720
)(

    input  wire        clk_vid,
    input  wire        rst_n_vid,
    input  wire        vid_hsync_in,
    input  wire        vid_vsync_in,
    input  wire        vid_de_in,
    input  wire [23:0] vid_rgb_in,

    output reg         vid_hsync_out,
    output reg         vid_vsync_out,
    output reg         vid_de_out,
    output reg  [23:0] vid_rgb_out,

    input  wire        fb_enable,
    input  wire        cursor_enable,
    input  wire [31:0] fb_base_addr,
    input  wire [11:0] cursor_x,
    input  wire [11:0] cursor_y,

    output reg         fb_active_stat,
    output reg         frame_toggle_stat,
    output reg         underrun_sticky_stat,

    input  wire        m_axi_aclk,
    input  wire        m_axi_aresetn,
    output wire [39:0] m_axi_araddr,
    output wire [7:0]  m_axi_arlen,
    output wire [2:0]  m_axi_arsize,
    output wire [1:0]  m_axi_arburst,
    output wire [0:0]  m_axi_arlock,
    output wire [3:0]  m_axi_arcache,
    output wire [2:0]  m_axi_arprot,
    output wire [3:0]  m_axi_arqos,
    output wire [5:0]  m_axi_arid,
    output reg         m_axi_arvalid,
    input  wire        m_axi_arready,
    input  wire [5:0]  m_axi_rid,
    input  wire [63:0] m_axi_rdata,
    input  wire [1:0]  m_axi_rresp,
    input  wire        m_axi_rlast,
    input  wire        m_axi_rvalid,
    output wire        m_axi_rready,

    output wire [39:0] m_axi_awaddr,
    output wire [7:0]  m_axi_awlen,
    output wire [2:0]  m_axi_awsize,
    output wire [1:0]  m_axi_awburst,
    output wire [0:0]  m_axi_awlock,
    output wire [3:0]  m_axi_awcache,
    output wire [2:0]  m_axi_awprot,
    output wire [3:0]  m_axi_awqos,
    output wire [5:0]  m_axi_awid,
    output wire        m_axi_awvalid,
    input  wire        m_axi_awready,
    output wire [63:0] m_axi_wdata,
    output wire [7:0]  m_axi_wstrb,
    output wire        m_axi_wlast,
    output wire        m_axi_wvalid,
    input  wire        m_axi_wready,
    input  wire [5:0]  m_axi_bid,
    input  wire [1:0]  m_axi_bresp,
    input  wire        m_axi_bvalid,
    output wire        m_axi_bready
);

    localparam [15:0] BURSTS_PER_FRAME = 16'd14400;
    localparam [31:0] BYTES_PER_BURST  = 32'd128;

    assign m_axi_awaddr  = 40'd0;
    assign m_axi_awlen   = 8'd0;
    assign m_axi_awsize  = 3'b011;
    assign m_axi_awburst = 2'b01;
    assign m_axi_awlock  = 1'b0;
    assign m_axi_awcache = 4'b0011;
    assign m_axi_awprot  = 3'b000;
    assign m_axi_awqos   = 4'b0000;
    assign m_axi_awid    = 6'd0;
    assign m_axi_awvalid = 1'b0;
    assign m_axi_wdata   = 64'd0;
    assign m_axi_wstrb   = 8'hFF;
    assign m_axi_wlast   = 1'b0;
    assign m_axi_wvalid  = 1'b0;
    assign m_axi_bready  = 1'b1;

    reg [31:0] ar_byte_addr;
    assign m_axi_araddr  = {8'd0, ar_byte_addr};
    assign m_axi_arlen   = 8'd15;
    assign m_axi_arsize  = 3'b011;
    assign m_axi_arburst = 2'b01;
    assign m_axi_arlock  = 1'b0;
    assign m_axi_arcache = 4'b0011;
    assign m_axi_arprot  = 3'b000;
    assign m_axi_arqos   = 4'b1000;
    assign m_axi_arid    = 6'd0;

    reg        vid_vsync_prev;
    reg        vid_de_prev;
    reg [11:0] vid_x;
    reg [11:0] vid_y;
    reg        vid_vsync_toggle;

    wire vid_vsync_rise = vid_vsync_in && !vid_vsync_prev;

    always @(posedge clk_vid or negedge rst_n_vid) begin
        if (!rst_n_vid) begin
            vid_vsync_prev   <= 1'b0;
            vid_de_prev      <= 1'b0;
            vid_x            <= 12'd0;
            vid_y            <= 12'd0;
            vid_vsync_toggle <= 1'b0;
        end else begin
            vid_vsync_prev <= vid_vsync_in;
            vid_de_prev    <= vid_de_in;
            if (vid_vsync_rise) begin
                vid_vsync_toggle <= ~vid_vsync_toggle;
                vid_y            <= 12'd0;
                vid_x            <= 12'd0;
            end else if (vid_de_in) begin
                vid_x <= vid_x + 12'd1;
            end else if (vid_de_prev && !vid_de_in) begin
                vid_x <= 12'd0;
                vid_y <= vid_y + 12'd1;
            end else begin
                vid_x <= 12'd0;
            end
        end
    end

    (* ASYNC_REG = "TRUE" *) reg vs_sync1, vs_sync2, vs_sync3;
    always @(posedge m_axi_aclk) begin
        if (!m_axi_aresetn) begin
            vs_sync1 <= 1'b0;
            vs_sync2 <= 1'b0;
            vs_sync3 <= 1'b0;
        end else begin
            vs_sync1 <= vid_vsync_toggle;
            vs_sync2 <= vs_sync1;
            vs_sync3 <= vs_sync2;
        end
    end
    wire axi_frame_start = (vs_sync2 ^ vs_sync3);

    (* ASYNC_REG = "TRUE" *) reg        fb_en_v1, fb_en_v2;
    reg        fb_en_frame;
    (* ASYNC_REG = "TRUE" *) reg        cur_en_v1, cur_en_v2;
    (* ASYNC_REG = "TRUE" *) reg [11:0] cur_x_v1, cur_x_v2;
    (* ASYNC_REG = "TRUE" *) reg [11:0] cur_y_v1, cur_y_v2;

    wire fb_enable_eff = fb_enable && (fb_base_addr != 32'd0);

    always @(posedge clk_vid or negedge rst_n_vid) begin
        if (!rst_n_vid) begin
            fb_en_v1    <= 1'b0; fb_en_v2    <= 1'b0;
            fb_en_frame <= 1'b0;
            cur_en_v1   <= 1'b0; cur_en_v2   <= 1'b0;
            cur_x_v1    <= 12'd640; cur_x_v2 <= 12'd640;
            cur_y_v1    <= 12'd360; cur_y_v2 <= 12'd360;
        end else begin
            fb_en_v1  <= fb_enable_eff; fb_en_v2  <= fb_en_v1;
            if (!fb_en_v2)          fb_en_frame <= 1'b0;
            else if (vid_vsync_rise) fb_en_frame <= fb_en_v2;
            cur_en_v1 <= cursor_enable; cur_en_v2 <= cur_en_v1;
            cur_x_v1  <= cursor_x;      cur_x_v2  <= cur_x_v1;
            cur_y_v1  <= cursor_y;      cur_y_v2  <= cur_y_v1;
        end
    end

    reg         fifo_rst;
    wire        fifo_wr_rst_busy;
    wire        fifo_rd_rst_busy;
    wire        fifo_full;
    wire        fifo_empty;
    wire [63:0] fifo_dout;
    wire [10:0] fifo_wr_count;

    wire        fifo_wr_en = m_axi_rvalid && m_axi_rready && !fifo_full && !fifo_wr_rst_busy;
    wire        fifo_rd_en = fb_en_frame && vid_de_in && (vid_x[1:0] == 2'b11) && !fifo_empty && !fifo_rd_rst_busy;

    xpm_fifo_async #(
        .CDC_SYNC_STAGES     (2),
        .DOUT_RESET_VALUE    ("0"),
        .ECC_MODE            ("no_ecc"),
        .FIFO_MEMORY_TYPE    ("block"),
        .FIFO_READ_LATENCY   (0),
        .FIFO_WRITE_DEPTH    (1024),
        .FULL_RESET_VALUE    (0),
        .PROG_EMPTY_THRESH   (16),
        .PROG_FULL_THRESH    (960),
        .RD_DATA_COUNT_WIDTH (11),
        .READ_DATA_WIDTH     (64),
        .READ_MODE           ("fwft"),
        .RELATED_CLOCKS      (0),
        .SIM_ASSERT_CHK      (0),
        .USE_ADV_FEATURES    ("0004"),
        .WAKEUP_TIME         (0),
        .WRITE_DATA_WIDTH    (64),
        .WR_DATA_COUNT_WIDTH (11)
    ) u_fb_fifo (
        .rst           (fifo_rst),
        .wr_clk        (m_axi_aclk),
        .wr_en         (fifo_wr_en),
        .din           (m_axi_rdata),
        .full          (fifo_full),
        .wr_data_count (fifo_wr_count),
        .wr_rst_busy   (fifo_wr_rst_busy),
        .rd_clk        (clk_vid),
        .rd_en         (fifo_rd_en),
        .dout          (fifo_dout),
        .empty         (fifo_empty),
        .rd_rst_busy   (fifo_rd_rst_busy),
        .sleep         (1'b0),
        .injectsbiterr (1'b0),
        .injectdbiterr (1'b0)
    );

    localparam [2:0] ST_IDLE       = 3'd0,
                     ST_RST_HOLD   = 3'd1,
                     ST_RST_WAIT   = 3'd2,
                     ST_ACTIVE     = 3'd3,
                     ST_DRAIN      = 3'd4;

    reg [2:0]  axi_state;
    reg [5:0]  rst_cnt;
    reg [15:0] bursts_issued;
    reg [15:0] bursts_rcvd;
    reg [31:0] frame_base_latched;
    reg [5:0]  outstanding_bursts;

    assign m_axi_rready = (axi_state == ST_ACTIVE || axi_state == ST_DRAIN) ? !fifo_full : 1'b1;

    wire [10:0] projected_fill = fifo_wr_count + {outstanding_bursts, 4'd0};

    always @(posedge m_axi_aclk) begin
        if (!m_axi_aresetn) begin
            axi_state            <= ST_IDLE;
            fifo_rst             <= 1'b1;
            rst_cnt              <= 6'd0;
            m_axi_arvalid        <= 1'b0;
            ar_byte_addr         <= 32'd0;
            bursts_issued        <= 16'd0;
            bursts_rcvd          <= 16'd0;
            outstanding_bursts   <= 6'd0;
            frame_base_latched   <= 32'd0;
            fb_active_stat       <= 1'b0;
            frame_toggle_stat    <= 1'b0;
        end else begin

            if (m_axi_rvalid && m_axi_rready && m_axi_rlast) begin
                bursts_rcvd <= bursts_rcvd + 16'd1;
            end

            case ({(m_axi_arvalid && m_axi_arready), (m_axi_rvalid && m_axi_rready && m_axi_rlast)})
                2'b10: outstanding_bursts <= outstanding_bursts + 6'd1;
                2'b01: outstanding_bursts <= (outstanding_bursts > 0) ? (outstanding_bursts - 6'd1) : 6'd0;
                default: ;
            endcase

            case (axi_state)
                ST_IDLE: begin
                    m_axi_arvalid  <= 1'b0;
                    fifo_rst       <= 1'b0;
                    fb_active_stat <= fb_enable_eff;
                    if (axi_frame_start && fb_enable_eff && (outstanding_bursts == 6'd0)) begin
                        frame_base_latched <= {fb_base_addr[31:6], 6'd0};
                        fifo_rst           <= 1'b1;
                        rst_cnt            <= 6'd0;
                        axi_state          <= ST_RST_HOLD;
                    end
                end

                ST_RST_HOLD: begin
                    m_axi_arvalid <= 1'b0;
                    if (rst_cnt < 6'd15) begin
                        rst_cnt <= rst_cnt + 6'd1;
                    end else begin
                        fifo_rst <= 1'b0;
                        rst_cnt  <= 6'd0;
                        axi_state <= ST_RST_WAIT;
                    end
                end

                ST_RST_WAIT: begin
                    if (rst_cnt < 6'd24 || fifo_wr_rst_busy) begin
                        if (rst_cnt < 6'd63) rst_cnt <= rst_cnt + 6'd1;
                    end else begin
                        ar_byte_addr  <= frame_base_latched;
                        bursts_issued <= 16'd0;
                        bursts_rcvd   <= 16'd0;
                        frame_toggle_stat <= ~frame_toggle_stat;
                        axi_state     <= ST_ACTIVE;
                    end
                end

                ST_ACTIVE: begin
                    fb_active_stat <= fb_enable_eff;
                    if (!fb_enable_eff || axi_frame_start) begin

                        m_axi_arvalid <= 1'b0;
                        axi_state     <= ST_DRAIN;
                    end else begin
                        if (m_axi_arvalid && m_axi_arready) begin
                            m_axi_arvalid <= 1'b0;
                            ar_byte_addr  <= ar_byte_addr + BYTES_PER_BURST;
                            bursts_issued <= bursts_issued + 16'd1;
                        end else if (!m_axi_arvalid &&
                                     (bursts_issued < BURSTS_PER_FRAME) &&
                                     (outstanding_bursts < 6'd8) &&
                                     (projected_fill <= 11'd880)) begin
                            m_axi_arvalid <= 1'b1;
                        end

                        if ((bursts_issued == BURSTS_PER_FRAME) && (bursts_rcvd == BURSTS_PER_FRAME)) begin
                            axi_state <= ST_IDLE;
                        end
                    end
                end

                ST_DRAIN: begin
                    m_axi_arvalid <= 1'b0;
                    if (outstanding_bursts == 6'd0) begin
                        if (fb_enable_eff) begin
                            frame_base_latched <= {fb_base_addr[31:6], 6'd0};
                            fifo_rst           <= 1'b1;
                            rst_cnt            <= 6'd0;
                            axi_state          <= ST_RST_HOLD;
                        end else begin
                            fb_active_stat     <= 1'b0;
                            axi_state          <= ST_IDLE;
                        end
                    end
                end

                default: axi_state <= ST_IDLE;
            endcase
        end
    end

    reg underrun_vid_tog;
    always @(posedge clk_vid or negedge rst_n_vid) begin
        if (!rst_n_vid) underrun_vid_tog <= 1'b0;
        else if (fb_en_frame && vid_de_in && fifo_empty) underrun_vid_tog <= ~underrun_vid_tog;
    end
    (* ASYNC_REG = "TRUE" *) reg ur_s1, ur_s2, ur_s3;
    always @(posedge m_axi_aclk) begin
        if (!m_axi_aresetn) begin
            ur_s1 <= 1'b0; ur_s2 <= 1'b0; ur_s3 <= 1'b0;
            underrun_sticky_stat <= 1'b0;
        end else begin
            ur_s1 <= underrun_vid_tog; ur_s2 <= ur_s1; ur_s3 <= ur_s2;
            if (!fb_enable_eff) underrun_sticky_stat <= 1'b0;
            else if (ur_s2 ^ ur_s3) underrun_sticky_stat <= 1'b1;
        end
    end

    reg [15:0] cur_fb_px;
    always @(*) begin
        case (vid_x[1:0])
            2'd0: cur_fb_px = fifo_dout[15:0];
            2'd1: cur_fb_px = fifo_dout[31:16];
            2'd2: cur_fb_px = fifo_dout[47:32];
            2'd3: cur_fb_px = fifo_dout[63:48];
        endcase
    end

    wire [23:0] fb_rgb888 = {
        cur_fb_px[14:10], cur_fb_px[14:12],
        cur_fb_px[9:5],   cur_fb_px[9:7],
        cur_fb_px[4:0],   cur_fb_px[4:2]
    };

    wire fb_pixel_opaque = fb_en_frame && !fifo_empty && !fifo_rd_rst_busy && cur_fb_px[15];

    wire signed [12:0] cdx = $signed({1'b0, vid_x}) - $signed({1'b0, cur_x_v2});
    wire signed [12:0] cdy = $signed({1'b0, vid_y}) - $signed({1'b0, cur_y_v2});
    wire in_cursor_box = cur_en_v2 && vid_de_in && (cdx >= 0) && (cdx < 13'sd12) && (cdy >= 0) && (cdy < 13'sd16);

    reg [11:0] cur_outline_row, cur_fill_row;
    always @(*) begin
        case (cdy[3:0])
            4'd0:  begin cur_outline_row = 12'b100000000000; cur_fill_row = 12'b000000000000; end
            4'd1:  begin cur_outline_row = 12'b110000000000; cur_fill_row = 12'b000000000000; end
            4'd2:  begin cur_outline_row = 12'b101000000000; cur_fill_row = 12'b010000000000; end
            4'd3:  begin cur_outline_row = 12'b100100000000; cur_fill_row = 12'b011000000000; end
            4'd4:  begin cur_outline_row = 12'b100010000000; cur_fill_row = 12'b011100000000; end
            4'd5:  begin cur_outline_row = 12'b100001000000; cur_fill_row = 12'b011110000000; end
            4'd6:  begin cur_outline_row = 12'b100000100000; cur_fill_row = 12'b011111000000; end
            4'd7:  begin cur_outline_row = 12'b100000010000; cur_fill_row = 12'b011111100000; end
            4'd8:  begin cur_outline_row = 12'b100000001000; cur_fill_row = 12'b011111110000; end
            4'd9:  begin cur_outline_row = 12'b100000000100; cur_fill_row = 12'b011111111000; end
            4'd10: begin cur_outline_row = 12'b100000111110; cur_fill_row = 12'b011111000000; end
            4'd11: begin cur_outline_row = 12'b100100100000; cur_fill_row = 12'b011011000000; end
            4'd12: begin cur_outline_row = 12'b101010010000; cur_fill_row = 12'b010001100000; end
            4'd13: begin cur_outline_row = 12'b110001001000; cur_fill_row = 12'b000001100000; end
            4'd14: begin cur_outline_row = 12'b100000101000; cur_fill_row = 12'b000000110000; end
            4'd15: begin cur_outline_row = 12'b000000011000; cur_fill_row = 12'b000000000000; end
        endcase
    end

    wire [3:0] bit_idx   = 4'd11 - cdx[3:0];
    wire cur_is_outline  = in_cursor_box && cur_outline_row[bit_idx];
    wire cur_is_fill     = in_cursor_box && cur_fill_row[bit_idx];

    always @(posedge clk_vid or negedge rst_n_vid) begin
        if (!rst_n_vid) begin
            vid_hsync_out <= 1'b0;
            vid_vsync_out <= 1'b0;
            vid_de_out    <= 1'b0;
            vid_rgb_out   <= 24'd0;
        end else begin
            vid_hsync_out <= vid_hsync_in;
            vid_vsync_out <= vid_vsync_in;
            vid_de_out    <= vid_de_in;
            if (!vid_de_in) begin
                vid_rgb_out <= 24'd0;
            end else if (cur_is_outline) begin
                vid_rgb_out <= 24'h081018;
            end else if (cur_is_fill) begin
                vid_rgb_out <= 24'hF4FCFF;
            end else if (fb_pixel_opaque) begin
                vid_rgb_out <= fb_rgb888;
            end else begin
                vid_rgb_out <= vid_rgb_in;
            end
        end
    end

endmodule
