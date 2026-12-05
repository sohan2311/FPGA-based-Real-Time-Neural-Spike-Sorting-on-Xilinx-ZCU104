`timescale 1ns / 1ps

module zcu104_hdmi_top (

    input  wire [3:0] btn,
    input  wire [3:0] dip_sw,
    output wire [3:0] led,

    output wire       ad2_spike_flag,
    output wire       ad2_valid,
    output wire [1:0] ad2_cluster_id,
    output wire [3:0] ad2_event_cnt,
    output wire       ad2_dac_pwm,

    inout  wire       fmch_iic_scl_io,
    inout  wire       fmch_iic_sda_io,
    output wire       IDT_8T49N241_RST_OUT,
    input  wire       IDT_8T49N241_LOL_IN,
    input  wire       TX_HPD_IN,
    output wire       TX_EN_OUT,

    input  wire       TX_REFCLK_P_IN,
    input  wire       TX_REFCLK_N_IN,
    input  wire [2:0] HDMI_RX_DAT_P_IN,
    input  wire [2:0] HDMI_RX_DAT_N_IN,
    output wire [2:0] HDMI_TX_DAT_P_OUT,
    output wire [2:0] HDMI_TX_DAT_N_OUT,
    output wire       HDMI_TX_CLK_P_OUT,
    output wire       HDMI_TX_CLK_N_OUT
);

    wire       pl_clk0_100;
    wire       pl_clk1_25;
    wire       pl_resetn0;
    wire       axi_aresetn;
    wire [3:0] hdmi_ctrl_o;
    wire [3:0] hdmi_stat_i;

    wire [39:0] ds_awaddr, ds_araddr;
    wire [2:0]  ds_awprot, ds_arprot;
    wire        ds_awvalid, ds_awready;
    wire [31:0] ds_wdata, ds_rdata;
    wire [3:0]  ds_wstrb;
    wire        ds_wvalid, ds_wready;
    wire [1:0]  ds_bresp, ds_rresp;
    wire        ds_bvalid, ds_rready;
    wire        ds_arvalid, ds_arready;
    wire        ds_rvalid, ds_bready;

    wire [39:0] fb_araddr,  fb_awaddr;
    wire [7:0]  fb_arlen,   fb_awlen;
    wire [2:0]  fb_arsize,  fb_awsize;
    wire [1:0]  fb_arburst, fb_awburst;
    wire [0:0]  fb_arlock,  fb_awlock;
    wire [3:0]  fb_arcache, fb_awcache;
    wire [2:0]  fb_arprot,  fb_awprot;
    wire [3:0]  fb_arqos,   fb_awqos;
    wire [5:0]  fb_arid,    fb_awid;
    wire        fb_arvalid, fb_arready, fb_awvalid, fb_awready;
    wire [63:0] fb_rdata,   fb_wdata;
    wire [7:0]  fb_wstrb;
    wire [5:0]  fb_rid,     fb_bid;
    wire [1:0]  fb_rresp,   fb_bresp;
    wire        fb_rlast,   fb_rvalid, fb_rready;
    wire        fb_wlast,   fb_wvalid, fb_wready, fb_bvalid, fb_bready;

    wire       clk_tmds_pix;
    wire       rst_n_pix;
    wire       gth_tx_done;
    wire       tx_mmcm_locked;

    neural_spike_bd_wrapper u_bd (
        .M_AXI_DATASET_araddr  (ds_araddr),
        .M_AXI_DATASET_arprot  (ds_arprot),
        .M_AXI_DATASET_arready (ds_arready),
        .M_AXI_DATASET_arvalid (ds_arvalid),
        .M_AXI_DATASET_awaddr  (ds_awaddr),
        .M_AXI_DATASET_awprot  (ds_awprot),
        .M_AXI_DATASET_awready (ds_awready),
        .M_AXI_DATASET_awvalid (ds_awvalid),
        .M_AXI_DATASET_bready  (ds_bready),
        .M_AXI_DATASET_bresp   (ds_bresp),
        .M_AXI_DATASET_bvalid  (ds_bvalid),
        .M_AXI_DATASET_rdata   (ds_rdata),
        .M_AXI_DATASET_rready  (ds_rready),
        .M_AXI_DATASET_rresp   (ds_rresp),
        .M_AXI_DATASET_rvalid  (ds_rvalid),
        .M_AXI_DATASET_wdata   (ds_wdata),
        .M_AXI_DATASET_wready  (ds_wready),
        .M_AXI_DATASET_wstrb   (ds_wstrb),
        .M_AXI_DATASET_wvalid  (ds_wvalid),
        .S_AXI_HP0_araddr      ({9'd0, fb_araddr}),
        .S_AXI_HP0_arburst     (fb_arburst),
        .S_AXI_HP0_arcache     (fb_arcache),
        .S_AXI_HP0_arid        (fb_arid),
        .S_AXI_HP0_arlen       (fb_arlen),
        .S_AXI_HP0_arlock      (fb_arlock),
        .S_AXI_HP0_arprot      (fb_arprot),
        .S_AXI_HP0_arqos       (fb_arqos),
        .S_AXI_HP0_arready     (fb_arready),
        .S_AXI_HP0_arsize      (fb_arsize),
        .S_AXI_HP0_aruser      (1'b0),
        .S_AXI_HP0_arvalid     (fb_arvalid),
        .S_AXI_HP0_awaddr      ({9'd0, fb_awaddr}),
        .S_AXI_HP0_awburst     (fb_awburst),
        .S_AXI_HP0_awcache     (fb_awcache),
        .S_AXI_HP0_awid        (fb_awid),
        .S_AXI_HP0_awlen       (fb_awlen),
        .S_AXI_HP0_awlock      (fb_awlock),
        .S_AXI_HP0_awprot      (fb_awprot),
        .S_AXI_HP0_awqos       (fb_awqos),
        .S_AXI_HP0_awready     (fb_awready),
        .S_AXI_HP0_awsize      (fb_awsize),
        .S_AXI_HP0_awuser      (1'b0),
        .S_AXI_HP0_awvalid     (fb_awvalid),
        .S_AXI_HP0_bid         (fb_bid),
        .S_AXI_HP0_bready      (fb_bready),
        .S_AXI_HP0_bresp       (fb_bresp),
        .S_AXI_HP0_bvalid      (fb_bvalid),
        .S_AXI_HP0_rdata       (fb_rdata),
        .S_AXI_HP0_rid         (fb_rid),
        .S_AXI_HP0_rlast       (fb_rlast),
        .S_AXI_HP0_rready      (fb_rready),
        .S_AXI_HP0_rresp       (fb_rresp),
        .S_AXI_HP0_rvalid      (fb_rvalid),
        .S_AXI_HP0_wdata       (fb_wdata),
        .S_AXI_HP0_wlast       (fb_wlast),
        .S_AXI_HP0_wready      (fb_wready),
        .S_AXI_HP0_wstrb       (fb_wstrb),
        .S_AXI_HP0_wvalid      (fb_wvalid),
        .axi_aresetn           (axi_aresetn),
        .fmch_iic_scl_io       (fmch_iic_scl_io),
        .fmch_iic_sda_io       (fmch_iic_sda_io),
        .hdmi_ctrl_o           (hdmi_ctrl_o),
        .hdmi_stat_i           (hdmi_stat_i),
        .pl_clk0               (pl_clk0_100),
        .pl_clk1               (pl_clk1_25),
        .pl_resetn0            (pl_resetn0)
    );

    assign IDT_8T49N241_RST_OUT = hdmi_ctrl_o[0];
    assign TX_EN_OUT            = 1'b1;

    assign hdmi_stat_i = {
        tx_mmcm_locked,
        gth_tx_done,
        TX_HPD_IN,
        IDT_8T49N241_LOL_IN
    };

    wire        vid_hsync;
    wire        vid_vsync;
    wire        vid_de;
    wire [35:0] dp_pixel_bus;
    wire [23:0] vid_rgb = {dp_pixel_bus[35:28], dp_pixel_bus[23:16], dp_pixel_bus[11:4]};

    wire        clk_proc;
    wire        rst_n_proc;
    wire        ext_active_wire;
    wire [15:0] ext_sample_wire;
    wire [1:0]  ext_channel_wire;
    wire        ext_valid_wire;
    wire        soft_pause_w, soft_reset_w, soft_sens_en_w;
    wire [1:0]  soft_sens_sel_w;
    wire [31:0] total_spikes_w, count_u1_w, count_u2_w, count_u3_w;
    wire [31:0] ch0_spikes_w, ch1_spikes_w, ch2_spikes_w, ch3_spikes_w;
    wire [7:0]  rate_u1_w, rate_u2_w, rate_u3_w;
    wire [15:0] latency_cyc_w;

    wire        fb_enable_w, cursor_enable_w;
    wire [31:0] fb_base_addr_w;
    wire [11:0] cursor_x_w, cursor_y_w;
    wire        fb_active_stat_w, frame_toggle_stat_w, underrun_stat_w;

    axi_dataset_ctrl #(
        .DEPTH (4096)
    ) u_dataset_ctrl (
        .s_axi_aclk        (pl_clk0_100),
        .s_axi_aresetn     (axi_aresetn),
        .s_axi_awaddr      (ds_awaddr[15:0]),
        .s_axi_awprot      (ds_awprot),
        .s_axi_awvalid     (ds_awvalid),
        .s_axi_awready     (ds_awready),
        .s_axi_wdata       (ds_wdata),
        .s_axi_wstrb       (ds_wstrb),
        .s_axi_wvalid      (ds_wvalid),
        .s_axi_wready      (ds_wready),
        .s_axi_bresp       (ds_bresp),
        .s_axi_bvalid      (ds_bvalid),
        .s_axi_bready      (ds_bready),
        .s_axi_araddr      (ds_araddr[15:0]),
        .s_axi_arprot      (ds_arprot),
        .s_axi_arvalid     (ds_arvalid),
        .s_axi_arready     (ds_arready),
        .s_axi_rdata       (ds_rdata),
        .s_axi_rresp       (ds_rresp),
        .s_axi_rvalid      (ds_rvalid),
        .s_axi_rready      (ds_rready),
        .clk_proc          (clk_proc),
        .rst_n_proc        (rst_n_proc),
        .dip_sw_in         (dip_sw),
        .ext_active_out    (ext_active_wire),
        .ext_sample_out    (ext_sample_wire),
        .ext_channel_out   (ext_channel_wire),
        .ext_valid_out     (ext_valid_wire),
        .soft_pause_out    (soft_pause_w),
        .soft_reset_out    (soft_reset_w),
        .soft_sens_en_out  (soft_sens_en_w),
        .soft_sens_sel_out (soft_sens_sel_w),
        .total_spikes_in   (total_spikes_w),
        .count_u1_in       (count_u1_w),
        .count_u2_in       (count_u2_w),
        .count_u3_in       (count_u3_w),
        .ch0_spikes_in     (ch0_spikes_w),
        .ch1_spikes_in     (ch1_spikes_w),
        .ch2_spikes_in     (ch2_spikes_w),
        .ch3_spikes_in     (ch3_spikes_w),
        .rate_u1_in        (rate_u1_w),
        .rate_u2_in        (rate_u2_w),
        .rate_u3_in        (rate_u3_w),
        .latency_cyc_in    (latency_cyc_w),
        .fb_enable_out     (fb_enable_w),
        .cursor_enable_out (cursor_enable_w),
        .fb_base_addr_out  (fb_base_addr_w),
        .cursor_x_out      (cursor_x_w),
        .cursor_y_out      (cursor_y_w),
        .fb_active_in      (fb_active_stat_w),
        .frame_toggle_in   (frame_toggle_stat_w),
        .underrun_sticky_in(underrun_stat_w)
    );

    neural_spike_top #(
        .DP_PIXEL_ORDER    (0),
        .USE_EXT_PIXEL_CLK (1)
    ) u_neural_spike_top (
        .pl_clk_100       (pl_clk0_100),
        .pl_resetn        (pl_resetn0),
        .ext_pixel_clk    (clk_tmds_pix),
        .ext_pixel_rst_n  (rst_n_pix),
        .btn              (btn),
        .dip_sw           (dip_sw),
        .led              (led),
        .ext_active_in    (ext_active_wire),
        .ext_sample_in    (ext_sample_wire),
        .ext_channel_in   (ext_channel_wire),
        .ext_valid_in     (ext_valid_wire),
        .soft_pause_in    (soft_pause_w),
        .soft_reset_in    (soft_reset_w),
        .soft_sens_en_in  (soft_sens_en_w),
        .soft_sens_sel_in (soft_sens_sel_w),
        .clk_proc_out     (clk_proc),
        .rst_n_proc_out   (rst_n_proc),
        .total_spikes_out (total_spikes_w),
        .count_u1_out     (count_u1_w),
        .count_u2_out     (count_u2_w),
        .count_u3_out     (count_u3_w),
        .ch0_spikes_out   (ch0_spikes_w),
        .ch1_spikes_out   (ch1_spikes_w),
        .ch2_spikes_out   (ch2_spikes_w),
        .ch3_spikes_out   (ch3_spikes_w),
        .rate_u1_out      (rate_u1_w),
        .rate_u2_out      (rate_u2_w),
        .rate_u3_out      (rate_u3_w),
        .latency_cyc_out  (latency_cyc_w),
        .dp_video_clk     (),
        .dp_hsync         (vid_hsync),
        .dp_vsync         (vid_vsync),
        .dp_de            (vid_de),
        .dp_pixel         (dp_pixel_bus),
        .ad2_spike_flag   (ad2_spike_flag),
        .ad2_valid        (ad2_valid),
        .ad2_cluster_id   (ad2_cluster_id),
        .ad2_event_cnt    (ad2_event_cnt),
        .ad2_dac_pwm      (ad2_dac_pwm)
    );

    wire        comp_hsync, comp_vsync, comp_de;
    wire [23:0] comp_rgb;

    axi_fb_overlay u_fb_overlay (
        .clk_vid              (clk_tmds_pix),
        .rst_n_vid            (rst_n_pix),
        .vid_hsync_in         (vid_hsync),
        .vid_vsync_in         (vid_vsync),
        .vid_de_in            (vid_de),
        .vid_rgb_in           (vid_rgb),
        .vid_hsync_out        (comp_hsync),
        .vid_vsync_out        (comp_vsync),
        .vid_de_out           (comp_de),
        .vid_rgb_out          (comp_rgb),
        .fb_enable            (fb_enable_w),
        .cursor_enable        (cursor_enable_w),
        .fb_base_addr         (fb_base_addr_w),
        .cursor_x             (cursor_x_w),
        .cursor_y             (cursor_y_w),
        .fb_active_stat       (fb_active_stat_w),
        .frame_toggle_stat    (frame_toggle_stat_w),
        .underrun_sticky_stat (underrun_stat_w),
        .m_axi_aclk           (pl_clk0_100),
        .m_axi_aresetn        (axi_aresetn),
        .m_axi_araddr         (fb_araddr),
        .m_axi_arlen          (fb_arlen),
        .m_axi_arsize         (fb_arsize),
        .m_axi_arburst        (fb_arburst),
        .m_axi_arlock         (fb_arlock),
        .m_axi_arcache        (fb_arcache),
        .m_axi_arprot         (fb_arprot),
        .m_axi_arqos          (fb_arqos),
        .m_axi_arid           (fb_arid),
        .m_axi_arvalid        (fb_arvalid),
        .m_axi_arready        (fb_arready),
        .m_axi_rid            (fb_rid),
        .m_axi_rdata          (fb_rdata),
        .m_axi_rresp          (fb_rresp),
        .m_axi_rlast          (fb_rlast),
        .m_axi_rvalid         (fb_rvalid),
        .m_axi_rready         (fb_rready),
        .m_axi_awaddr         (fb_awaddr),
        .m_axi_awlen          (fb_awlen),
        .m_axi_awsize         (fb_awsize),
        .m_axi_awburst        (fb_awburst),
        .m_axi_awlock         (fb_awlock),
        .m_axi_awcache        (fb_awcache),
        .m_axi_awprot         (fb_awprot),
        .m_axi_awqos          (fb_awqos),
        .m_axi_awid           (fb_awid),
        .m_axi_awvalid        (fb_awvalid),
        .m_axi_awready        (fb_awready),
        .m_axi_wdata          (fb_wdata),
        .m_axi_wstrb          (fb_wstrb),
        .m_axi_wlast          (fb_wlast),
        .m_axi_wvalid         (fb_wvalid),
        .m_axi_wready         (fb_wready),
        .m_axi_bid            (fb_bid),
        .m_axi_bresp          (fb_bresp),
        .m_axi_bvalid         (fb_bvalid),
        .m_axi_bready         (fb_bready)
    );

    hdmi_gth_tx u_hdmi_gth_tx (
        .clk_freerun_25    (pl_clk1_25),
        .pl_resetn         (pl_resetn0),
        .sw_gth_rst_n      (hdmi_ctrl_o[1]),
        .idt_lol_in        (IDT_8T49N241_LOL_IN),
        .vid_hsync         (comp_hsync),
        .vid_vsync         (comp_vsync),
        .vid_de            (comp_de),
        .vid_rgb           (comp_rgb),
        .clk_tmds_pix_out  (clk_tmds_pix),
        .rst_n_pix_out     (rst_n_pix),
        .gth_tx_done_out   (gth_tx_done),
        .tx_mmcm_locked_out(tx_mmcm_locked),
        .tx_refclk_p_in    (TX_REFCLK_P_IN),
        .tx_refclk_n_in    (TX_REFCLK_N_IN),
        .hdmi_rx_dat_p_in  (HDMI_RX_DAT_P_IN),
        .hdmi_rx_dat_n_in  (HDMI_RX_DAT_N_IN),
        .hdmi_tx_dat_p_out (HDMI_TX_DAT_P_OUT),
        .hdmi_tx_dat_n_out (HDMI_TX_DAT_N_OUT),
        .hdmi_tx_clk_p_out (HDMI_TX_CLK_P_OUT),
        .hdmi_tx_clk_n_out (HDMI_TX_CLK_N_OUT)
    );

endmodule
