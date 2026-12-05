`timescale 1ns / 1ps

module hdmi_gth_tx (

    input  wire        clk_freerun_25,
    input  wire        pl_resetn,

    input  wire        sw_gth_rst_n,
    input  wire        idt_lol_in,

    input  wire        vid_hsync,
    input  wire        vid_vsync,
    input  wire        vid_de,
    input  wire [23:0] vid_rgb,

    output wire        clk_tmds_pix_out,
    output wire        rst_n_pix_out,
    output wire        gth_tx_done_out,
    output wire        tx_mmcm_locked_out,

    input  wire        tx_refclk_p_in,
    input  wire        tx_refclk_n_in,
    input  wire [2:0]  hdmi_rx_dat_p_in,
    input  wire [2:0]  hdmi_rx_dat_n_in,
    output wire [2:0]  hdmi_tx_dat_p_out,
    output wire [2:0]  hdmi_tx_dat_n_out,
    output wire        hdmi_tx_clk_p_out,
    output wire        hdmi_tx_clk_n_out
);

    wire gtrefclk00;
    IBUFDS_GTE4 #(
        .REFCLK_EN_TX_PATH  (1'b0),
        .REFCLK_HROW_CK_SEL (2'b00),
        .REFCLK_ICNTL_RX    (2'b00)
    ) u_ibufds_gte4_txrefclk (
        .I     (tx_refclk_p_in),
        .IB    (tx_refclk_n_in),
        .CEB   (1'b0),
        .O     (gtrefclk00),
        .ODIV2 ()
    );

    (* ASYNC_REG = "TRUE" *) reg [1:0] idt_lol_sync    = 2'b11;
    (* ASYNC_REG = "TRUE" *) reg [1:0] sw_gth_rstn_sync = 2'b00;
    (* ASYNC_REG = "TRUE" *) reg [1:0] pl_rstn_sync    = 2'b00;

    always @(posedge clk_freerun_25) begin
        idt_lol_sync     <= {idt_lol_sync[0], idt_lol_in};
        sw_gth_rstn_sync <= {sw_gth_rstn_sync[0], sw_gth_rst_n};
        pl_rstn_sync     <= {pl_rstn_sync[0], pl_resetn};
    end

    wire gtwiz_reset_all = (~pl_rstn_sync[1]) | (~sw_gth_rstn_sync[1]) | idt_lol_sync[1];

    wire       tx_srcclk;
    wire       tx_usrclk;
    wire       tx_usrclk2;
    wire       tx_userclk_active;
    wire       rx_userclk_active;
    wire       gtwiz_reset_tx_done;
    wire       gtwiz_reset_rx_done;
    wire       gtwiz_reset_rx_cdr_stable;
    wire [2:0] gtpowergood;
    wire [2:0] rxpmaresetdone;
    wire [2:0] txpmaresetdone;
    wire [59:0] tx_userdata;
    wire [59:0] rx_userdata_unused;
    wire        qpll0outclk_unused;
    wire        qpll0outrefclk_unused;

    wire gtwiz_userclk_tx_reset = ~(&txpmaresetdone);
    wire gtwiz_userclk_rx_reset = 1'b1;

    gt_hdmi_tx u_gt_hdmi_tx (
        .gtwiz_userclk_tx_reset_in          (gtwiz_userclk_tx_reset),
        .gtwiz_userclk_tx_srcclk_out        (tx_srcclk),
        .gtwiz_userclk_tx_usrclk_out        (tx_usrclk),
        .gtwiz_userclk_tx_usrclk2_out       (tx_usrclk2),
        .gtwiz_userclk_tx_active_out        (tx_userclk_active),

        .gtwiz_userclk_rx_reset_in          (gtwiz_userclk_rx_reset),
        .gtwiz_userclk_rx_srcclk_out        (),
        .gtwiz_userclk_rx_usrclk_out        (),
        .gtwiz_userclk_rx_usrclk2_out       (),
        .gtwiz_userclk_rx_active_out        (rx_userclk_active),

        .gtwiz_reset_clk_freerun_in         (clk_freerun_25),
        .gtwiz_reset_all_in                 (gtwiz_reset_all),
        .gtwiz_reset_tx_pll_and_datapath_in (1'b0),
        .gtwiz_reset_tx_datapath_in         (1'b0),
        .gtwiz_reset_rx_pll_and_datapath_in (1'b1),
        .gtwiz_reset_rx_datapath_in         (1'b1),
        .gtwiz_reset_rx_cdr_stable_out      (gtwiz_reset_rx_cdr_stable),
        .gtwiz_reset_tx_done_out            (gtwiz_reset_tx_done),
        .gtwiz_reset_rx_done_out            (gtwiz_reset_rx_done),

        .gtwiz_userdata_tx_in               (tx_userdata),
        .gtwiz_userdata_rx_out              (rx_userdata_unused),

        .gtrefclk00_in                      (gtrefclk00),
        .qpll0outclk_out                    (qpll0outclk_unused),
        .qpll0outrefclk_out                 (qpll0outrefclk_unused),

        .gthrxn_in                          (hdmi_rx_dat_n_in),
        .gthrxp_in                          (hdmi_rx_dat_p_in),
        .gthtxn_out                         (hdmi_tx_dat_n_out),
        .gthtxp_out                         (hdmi_tx_dat_p_out),

        .gtpowergood_out                    (gtpowergood),
        .rxpmaresetdone_out                 (rxpmaresetdone),
        .txpmaresetdone_out                 (txpmaresetdone)
    );

    assign gth_tx_done_out = gtwiz_reset_tx_done;

    wire mmcm_fb, mmcm_fb_buf;
    wire clk_tmds_pix_unbuf, clk_tmds_pix;
    wire tx_mmcm_locked;

    (* ASYNC_REG = "TRUE" *) reg [1:0] tx_act_sync = 2'b00;
    always @(posedge clk_freerun_25) begin
        tx_act_sync <= {tx_act_sync[0], tx_userclk_active & gtwiz_reset_tx_done};
    end

    MMCME4_BASE #(
        .BANDWIDTH          ("OPTIMIZED"),
        .CLKFBOUT_MULT_F    (24.0),
        .CLKFBOUT_PHASE     (0.0),
        .CLKIN1_PERIOD      (26.936),
        .CLKOUT0_DIVIDE_F   (12.0),
        .CLKOUT1_DIVIDE     (24),
        .DIVCLK_DIVIDE      (1),
        .REF_JITTER1        (0.010),
        .STARTUP_WAIT       ("FALSE")
    ) u_tx_mmcm (
        .CLKOUT0      (clk_tmds_pix_unbuf),
        .CLKOUT0B     (),
        .CLKOUT1      (),
        .CLKOUT1B     (),
        .CLKOUT2      (),
        .CLKOUT2B     (),
        .CLKOUT3      (),
        .CLKOUT3B     (),
        .CLKOUT4      (),
        .CLKOUT5      (),
        .CLKOUT6      (),
        .CLKFBOUT     (mmcm_fb),
        .CLKFBOUTB    (),
        .LOCKED       (tx_mmcm_locked),
        .CLKIN1       (tx_usrclk2),
        .PWRDWN       (1'b0),
        .RST          (~tx_act_sync[1]),
        .CLKFBIN      (mmcm_fb_buf)
    );

    BUFG u_bufg_tx_fb  (.I(mmcm_fb),            .O(mmcm_fb_buf));
    BUFG u_bufg_tx_pix (.I(clk_tmds_pix_unbuf), .O(clk_tmds_pix));

    assign clk_tmds_pix_out   = clk_tmds_pix;
    assign tx_mmcm_locked_out = tx_mmcm_locked;

    (* ASYNC_REG = "TRUE" *) reg [2:0] pix_rst_sync = 3'b000;
    wire pix_rst_async = (~pl_resetn) | (~tx_mmcm_locked);
    always @(posedge clk_tmds_pix or posedge pix_rst_async) begin
        if (pix_rst_async) pix_rst_sync <= 3'b000;
        else               pix_rst_sync <= {pix_rst_sync[1:0], 1'b1};
    end
    wire rst_n_pix = pix_rst_sync[2];
    assign rst_n_pix_out = rst_n_pix;

    wire tx_tmds_clk_ddr;
    ODDRE1 #(
        .IS_C_INVERTED  (1'b0),
        .IS_D1_INVERTED (1'b0),
        .IS_D2_INVERTED (1'b0),
        .SIM_DEVICE     ("ULTRASCALE_PLUS"),
        .SRVAL          (1'b0)
    ) u_oddre1_tmds_clk (
        .Q  (tx_tmds_clk_ddr),
        .C  (clk_tmds_pix),
        .D1 (1'b1),
        .D2 (1'b0),
        .SR (~rst_n_pix)
    );

    OBUFDS u_obufds_tmds_clk (
        .I  (tx_tmds_clk_ddr),
        .O  (hdmi_tx_clk_p_out),
        .OB (hdmi_tx_clk_n_out)
    );

    wire [9:0] tmds_ch0, tmds_ch1, tmds_ch2;

    tmds_encoder u_tmds_b (
        .clk      (clk_tmds_pix),
        .rst_n    (rst_n_pix),
        .data_in  (vid_rgb[7:0]),
        .ctrl_in  ({vid_vsync, vid_hsync}),
        .de       (vid_de),
        .tmds_out (tmds_ch0)
    );

    tmds_encoder u_tmds_g (
        .clk      (clk_tmds_pix),
        .rst_n    (rst_n_pix),
        .data_in  (vid_rgb[15:8]),
        .ctrl_in  (2'b00),
        .de       (vid_de),
        .tmds_out (tmds_ch1)
    );

    tmds_encoder u_tmds_r (
        .clk      (clk_tmds_pix),
        .rst_n    (rst_n_pix),
        .data_in  (vid_rgb[23:16]),
        .ctrl_in  (2'b00),
        .de       (vid_de),
        .tmds_out (tmds_ch2)
    );

    reg        pair_phase;
    reg [9:0]  ch0_even, ch1_even, ch2_even;
    reg [59:0] fifo_din;
    reg        fifo_wr_en;

    always @(posedge clk_tmds_pix or negedge rst_n_pix) begin
        if (!rst_n_pix) begin
            pair_phase <= 1'b0;
            ch0_even   <= 10'b1101010100;
            ch1_even   <= 10'b1101010100;
            ch2_even   <= 10'b1101010100;
            fifo_din   <= {6{10'b1101010100}};
            fifo_wr_en <= 1'b0;
        end else begin
            if (!pair_phase) begin
                ch0_even   <= tmds_ch0;
                ch1_even   <= tmds_ch1;
                ch2_even   <= tmds_ch2;
                fifo_wr_en <= 1'b0;
                pair_phase <= 1'b1;
            end else begin

                fifo_din   <= {tmds_ch2, ch2_even, tmds_ch1, ch1_even, tmds_ch0, ch0_even};
                fifo_wr_en <= 1'b1;
                pair_phase <= 1'b0;
            end
        end
    end

    wire [59:0] fifo_dout;
    wire        fifo_full, fifo_empty, fifo_wr_rst_busy, fifo_rd_rst_busy;
    reg  [3:0]  preload_cnt = 4'd0;
    reg         rd_primed   = 1'b0;
    wire        fifo_rd_en  = rd_primed & (~fifo_empty) & (~fifo_rd_rst_busy);

    xpm_fifo_async #(
        .CDC_SYNC_STAGES    (2),
        .DOUT_RESET_VALUE   ("0"),
        .ECC_MODE           ("no_ecc"),
        .FIFO_MEMORY_TYPE   ("distributed"),
        .FIFO_READ_LATENCY  (0),
        .FIFO_WRITE_DEPTH   (16),
        .FULL_RESET_VALUE   (0),
        .PROG_EMPTY_THRESH  (3),
        .PROG_FULL_THRESH   (13),
        .RD_DATA_COUNT_WIDTH(5),
        .READ_DATA_WIDTH    (60),
        .READ_MODE          ("fwft"),
        .RELATED_CLOCKS     (0),
        .SIM_ASSERT_CHK     (0),
        .USE_ADV_FEATURES   ("0000"),
        .WAKEUP_TIME        (0),
        .WRITE_DATA_WIDTH   (60),
        .WR_DATA_COUNT_WIDTH(5)
    ) u_tmds_gearbox_fifo (
        .rst           (~rst_n_pix),
        .wr_clk        (clk_tmds_pix),
        .wr_en         (fifo_wr_en & (~fifo_wr_rst_busy) & (~fifo_full)),
        .din           (fifo_din),
        .full          (fifo_full),
        .wr_rst_busy   (fifo_wr_rst_busy),

        .rd_clk        (tx_usrclk2),
        .rd_en         (fifo_rd_en),
        .dout          (fifo_dout),
        .empty         (fifo_empty),
        .rd_rst_busy   (fifo_rd_rst_busy),

        .almost_empty  (),
        .almost_full   (),
        .data_valid    (),
        .dbiterr       (),
        .overflow      (),
        .prog_empty    (),
        .prog_full     (),
        .rd_data_count (),
        .sbiterr       (),
        .underflow     (),
        .wr_ack        (),
        .wr_data_count (),
        .injectdbiterr (1'b0),
        .injectsbiterr (1'b0),
        .sleep         (1'b0)
    );

    (* ASYNC_REG = "TRUE" *) reg [1:0] pix_rstn_usr2 = 2'b00;
    always @(posedge tx_usrclk2) begin
        pix_rstn_usr2 <= {pix_rstn_usr2[0], rst_n_pix & (~fifo_rd_rst_busy)};
    end

    always @(posedge tx_usrclk2) begin
        if (!pix_rstn_usr2[1]) begin
            preload_cnt <= 4'd0;
            rd_primed   <= 1'b0;
        end else if (!rd_primed) begin
            if (!fifo_empty) begin
                if (preload_cnt == 4'd6)
                    rd_primed <= 1'b1;
                else
                    preload_cnt <= preload_cnt + 1'b1;
            end
        end
    end

    reg [59:0] tx_userdata_r = {6{10'b1101010100}};
    always @(posedge tx_usrclk2) begin
        if (fifo_rd_en)
            tx_userdata_r <= fifo_dout;
        else
            tx_userdata_r <= {6{10'b1101010100}};
    end

    assign tx_userdata = tx_userdata_r;

endmodule
