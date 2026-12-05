//Copyright 1986-2022 Xilinx, Inc. All Rights Reserved.
//Copyright 2022-2023 Advanced Micro Devices, Inc. All Rights Reserved.
//--------------------------------------------------------------------------------
//Tool Version: Vivado v.2023.2 (win64) Build 4029153 Fri Oct 13 20:14:34 MDT 2023
//Date        : Sat Nov 14 18:20:24 2026
//Host        : DESKTOP-1F5G67C running 64-bit major release  (build 9200)
//Command     : generate_target neural_spike_bd_wrapper.bd
//Design      : neural_spike_bd_wrapper
//Purpose     : IP block netlist
//--------------------------------------------------------------------------------
`timescale 1 ps / 1 ps

module neural_spike_bd_wrapper
   (M_AXI_DATASET_araddr,
    M_AXI_DATASET_arprot,
    M_AXI_DATASET_arready,
    M_AXI_DATASET_arvalid,
    M_AXI_DATASET_awaddr,
    M_AXI_DATASET_awprot,
    M_AXI_DATASET_awready,
    M_AXI_DATASET_awvalid,
    M_AXI_DATASET_bready,
    M_AXI_DATASET_bresp,
    M_AXI_DATASET_bvalid,
    M_AXI_DATASET_rdata,
    M_AXI_DATASET_rready,
    M_AXI_DATASET_rresp,
    M_AXI_DATASET_rvalid,
    M_AXI_DATASET_wdata,
    M_AXI_DATASET_wready,
    M_AXI_DATASET_wstrb,
    M_AXI_DATASET_wvalid,
    S_AXI_HP0_araddr,
    S_AXI_HP0_arburst,
    S_AXI_HP0_arcache,
    S_AXI_HP0_arid,
    S_AXI_HP0_arlen,
    S_AXI_HP0_arlock,
    S_AXI_HP0_arprot,
    S_AXI_HP0_arqos,
    S_AXI_HP0_arready,
    S_AXI_HP0_arsize,
    S_AXI_HP0_aruser,
    S_AXI_HP0_arvalid,
    S_AXI_HP0_awaddr,
    S_AXI_HP0_awburst,
    S_AXI_HP0_awcache,
    S_AXI_HP0_awid,
    S_AXI_HP0_awlen,
    S_AXI_HP0_awlock,
    S_AXI_HP0_awprot,
    S_AXI_HP0_awqos,
    S_AXI_HP0_awready,
    S_AXI_HP0_awsize,
    S_AXI_HP0_awuser,
    S_AXI_HP0_awvalid,
    S_AXI_HP0_bid,
    S_AXI_HP0_bready,
    S_AXI_HP0_bresp,
    S_AXI_HP0_bvalid,
    S_AXI_HP0_rdata,
    S_AXI_HP0_rid,
    S_AXI_HP0_rlast,
    S_AXI_HP0_rready,
    S_AXI_HP0_rresp,
    S_AXI_HP0_rvalid,
    S_AXI_HP0_wdata,
    S_AXI_HP0_wlast,
    S_AXI_HP0_wready,
    S_AXI_HP0_wstrb,
    S_AXI_HP0_wvalid,
    axi_aresetn,
    fmch_iic_scl_io,
    fmch_iic_sda_io,
    hdmi_ctrl_o,
    hdmi_stat_i,
    pl_clk0,
    pl_clk1,
    pl_resetn0);
  output [39:0]M_AXI_DATASET_araddr;
  output [2:0]M_AXI_DATASET_arprot;
  input [0:0]M_AXI_DATASET_arready;
  output [0:0]M_AXI_DATASET_arvalid;
  output [39:0]M_AXI_DATASET_awaddr;
  output [2:0]M_AXI_DATASET_awprot;
  input [0:0]M_AXI_DATASET_awready;
  output [0:0]M_AXI_DATASET_awvalid;
  output [0:0]M_AXI_DATASET_bready;
  input [1:0]M_AXI_DATASET_bresp;
  input [0:0]M_AXI_DATASET_bvalid;
  input [31:0]M_AXI_DATASET_rdata;
  output [0:0]M_AXI_DATASET_rready;
  input [1:0]M_AXI_DATASET_rresp;
  input [0:0]M_AXI_DATASET_rvalid;
  output [31:0]M_AXI_DATASET_wdata;
  input [0:0]M_AXI_DATASET_wready;
  output [3:0]M_AXI_DATASET_wstrb;
  output [0:0]M_AXI_DATASET_wvalid;
  input [48:0]S_AXI_HP0_araddr;
  input [1:0]S_AXI_HP0_arburst;
  input [3:0]S_AXI_HP0_arcache;
  input [5:0]S_AXI_HP0_arid;
  input [7:0]S_AXI_HP0_arlen;
  input S_AXI_HP0_arlock;
  input [2:0]S_AXI_HP0_arprot;
  input [3:0]S_AXI_HP0_arqos;
  output S_AXI_HP0_arready;
  input [2:0]S_AXI_HP0_arsize;
  input S_AXI_HP0_aruser;
  input S_AXI_HP0_arvalid;
  input [48:0]S_AXI_HP0_awaddr;
  input [1:0]S_AXI_HP0_awburst;
  input [3:0]S_AXI_HP0_awcache;
  input [5:0]S_AXI_HP0_awid;
  input [7:0]S_AXI_HP0_awlen;
  input S_AXI_HP0_awlock;
  input [2:0]S_AXI_HP0_awprot;
  input [3:0]S_AXI_HP0_awqos;
  output S_AXI_HP0_awready;
  input [2:0]S_AXI_HP0_awsize;
  input S_AXI_HP0_awuser;
  input S_AXI_HP0_awvalid;
  output [5:0]S_AXI_HP0_bid;
  input S_AXI_HP0_bready;
  output [1:0]S_AXI_HP0_bresp;
  output S_AXI_HP0_bvalid;
  output [63:0]S_AXI_HP0_rdata;
  output [5:0]S_AXI_HP0_rid;
  output S_AXI_HP0_rlast;
  input S_AXI_HP0_rready;
  output [1:0]S_AXI_HP0_rresp;
  output S_AXI_HP0_rvalid;
  input [63:0]S_AXI_HP0_wdata;
  input S_AXI_HP0_wlast;
  output S_AXI_HP0_wready;
  input [7:0]S_AXI_HP0_wstrb;
  input S_AXI_HP0_wvalid;
  output [0:0]axi_aresetn;
  inout fmch_iic_scl_io;
  inout fmch_iic_sda_io;
  output [3:0]hdmi_ctrl_o;
  input [3:0]hdmi_stat_i;
  output pl_clk0;
  output pl_clk1;
  output pl_resetn0;

  wire [39:0]M_AXI_DATASET_araddr;
  wire [2:0]M_AXI_DATASET_arprot;
  wire [0:0]M_AXI_DATASET_arready;
  wire [0:0]M_AXI_DATASET_arvalid;
  wire [39:0]M_AXI_DATASET_awaddr;
  wire [2:0]M_AXI_DATASET_awprot;
  wire [0:0]M_AXI_DATASET_awready;
  wire [0:0]M_AXI_DATASET_awvalid;
  wire [0:0]M_AXI_DATASET_bready;
  wire [1:0]M_AXI_DATASET_bresp;
  wire [0:0]M_AXI_DATASET_bvalid;
  wire [31:0]M_AXI_DATASET_rdata;
  wire [0:0]M_AXI_DATASET_rready;
  wire [1:0]M_AXI_DATASET_rresp;
  wire [0:0]M_AXI_DATASET_rvalid;
  wire [31:0]M_AXI_DATASET_wdata;
  wire [0:0]M_AXI_DATASET_wready;
  wire [3:0]M_AXI_DATASET_wstrb;
  wire [0:0]M_AXI_DATASET_wvalid;
  wire [48:0]S_AXI_HP0_araddr;
  wire [1:0]S_AXI_HP0_arburst;
  wire [3:0]S_AXI_HP0_arcache;
  wire [5:0]S_AXI_HP0_arid;
  wire [7:0]S_AXI_HP0_arlen;
  wire S_AXI_HP0_arlock;
  wire [2:0]S_AXI_HP0_arprot;
  wire [3:0]S_AXI_HP0_arqos;
  wire S_AXI_HP0_arready;
  wire [2:0]S_AXI_HP0_arsize;
  wire S_AXI_HP0_aruser;
  wire S_AXI_HP0_arvalid;
  wire [48:0]S_AXI_HP0_awaddr;
  wire [1:0]S_AXI_HP0_awburst;
  wire [3:0]S_AXI_HP0_awcache;
  wire [5:0]S_AXI_HP0_awid;
  wire [7:0]S_AXI_HP0_awlen;
  wire S_AXI_HP0_awlock;
  wire [2:0]S_AXI_HP0_awprot;
  wire [3:0]S_AXI_HP0_awqos;
  wire S_AXI_HP0_awready;
  wire [2:0]S_AXI_HP0_awsize;
  wire S_AXI_HP0_awuser;
  wire S_AXI_HP0_awvalid;
  wire [5:0]S_AXI_HP0_bid;
  wire S_AXI_HP0_bready;
  wire [1:0]S_AXI_HP0_bresp;
  wire S_AXI_HP0_bvalid;
  wire [63:0]S_AXI_HP0_rdata;
  wire [5:0]S_AXI_HP0_rid;
  wire S_AXI_HP0_rlast;
  wire S_AXI_HP0_rready;
  wire [1:0]S_AXI_HP0_rresp;
  wire S_AXI_HP0_rvalid;
  wire [63:0]S_AXI_HP0_wdata;
  wire S_AXI_HP0_wlast;
  wire S_AXI_HP0_wready;
  wire [7:0]S_AXI_HP0_wstrb;
  wire S_AXI_HP0_wvalid;
  wire [0:0]axi_aresetn;
  wire fmch_iic_scl_i;
  wire fmch_iic_scl_io;
  wire fmch_iic_scl_o;
  wire fmch_iic_scl_t;
  wire fmch_iic_sda_i;
  wire fmch_iic_sda_io;
  wire fmch_iic_sda_o;
  wire fmch_iic_sda_t;
  wire [3:0]hdmi_ctrl_o;
  wire [3:0]hdmi_stat_i;
  wire pl_clk0;
  wire pl_clk1;
  wire pl_resetn0;

  IOBUF fmch_iic_scl_iobuf
       (.I(fmch_iic_scl_o),
        .IO(fmch_iic_scl_io),
        .O(fmch_iic_scl_i),
        .T(fmch_iic_scl_t));
  IOBUF fmch_iic_sda_iobuf
       (.I(fmch_iic_sda_o),
        .IO(fmch_iic_sda_io),
        .O(fmch_iic_sda_i),
        .T(fmch_iic_sda_t));
  neural_spike_bd neural_spike_bd_i
       (.M_AXI_DATASET_araddr(M_AXI_DATASET_araddr),
        .M_AXI_DATASET_arprot(M_AXI_DATASET_arprot),
        .M_AXI_DATASET_arready(M_AXI_DATASET_arready),
        .M_AXI_DATASET_arvalid(M_AXI_DATASET_arvalid),
        .M_AXI_DATASET_awaddr(M_AXI_DATASET_awaddr),
        .M_AXI_DATASET_awprot(M_AXI_DATASET_awprot),
        .M_AXI_DATASET_awready(M_AXI_DATASET_awready),
        .M_AXI_DATASET_awvalid(M_AXI_DATASET_awvalid),
        .M_AXI_DATASET_bready(M_AXI_DATASET_bready),
        .M_AXI_DATASET_bresp(M_AXI_DATASET_bresp),
        .M_AXI_DATASET_bvalid(M_AXI_DATASET_bvalid),
        .M_AXI_DATASET_rdata(M_AXI_DATASET_rdata),
        .M_AXI_DATASET_rready(M_AXI_DATASET_rready),
        .M_AXI_DATASET_rresp(M_AXI_DATASET_rresp),
        .M_AXI_DATASET_rvalid(M_AXI_DATASET_rvalid),
        .M_AXI_DATASET_wdata(M_AXI_DATASET_wdata),
        .M_AXI_DATASET_wready(M_AXI_DATASET_wready),
        .M_AXI_DATASET_wstrb(M_AXI_DATASET_wstrb),
        .M_AXI_DATASET_wvalid(M_AXI_DATASET_wvalid),
        .S_AXI_HP0_araddr(S_AXI_HP0_araddr),
        .S_AXI_HP0_arburst(S_AXI_HP0_arburst),
        .S_AXI_HP0_arcache(S_AXI_HP0_arcache),
        .S_AXI_HP0_arid(S_AXI_HP0_arid),
        .S_AXI_HP0_arlen(S_AXI_HP0_arlen),
        .S_AXI_HP0_arlock(S_AXI_HP0_arlock),
        .S_AXI_HP0_arprot(S_AXI_HP0_arprot),
        .S_AXI_HP0_arqos(S_AXI_HP0_arqos),
        .S_AXI_HP0_arready(S_AXI_HP0_arready),
        .S_AXI_HP0_arsize(S_AXI_HP0_arsize),
        .S_AXI_HP0_aruser(S_AXI_HP0_aruser),
        .S_AXI_HP0_arvalid(S_AXI_HP0_arvalid),
        .S_AXI_HP0_awaddr(S_AXI_HP0_awaddr),
        .S_AXI_HP0_awburst(S_AXI_HP0_awburst),
        .S_AXI_HP0_awcache(S_AXI_HP0_awcache),
        .S_AXI_HP0_awid(S_AXI_HP0_awid),
        .S_AXI_HP0_awlen(S_AXI_HP0_awlen),
        .S_AXI_HP0_awlock(S_AXI_HP0_awlock),
        .S_AXI_HP0_awprot(S_AXI_HP0_awprot),
        .S_AXI_HP0_awqos(S_AXI_HP0_awqos),
        .S_AXI_HP0_awready(S_AXI_HP0_awready),
        .S_AXI_HP0_awsize(S_AXI_HP0_awsize),
        .S_AXI_HP0_awuser(S_AXI_HP0_awuser),
        .S_AXI_HP0_awvalid(S_AXI_HP0_awvalid),
        .S_AXI_HP0_bid(S_AXI_HP0_bid),
        .S_AXI_HP0_bready(S_AXI_HP0_bready),
        .S_AXI_HP0_bresp(S_AXI_HP0_bresp),
        .S_AXI_HP0_bvalid(S_AXI_HP0_bvalid),
        .S_AXI_HP0_rdata(S_AXI_HP0_rdata),
        .S_AXI_HP0_rid(S_AXI_HP0_rid),
        .S_AXI_HP0_rlast(S_AXI_HP0_rlast),
        .S_AXI_HP0_rready(S_AXI_HP0_rready),
        .S_AXI_HP0_rresp(S_AXI_HP0_rresp),
        .S_AXI_HP0_rvalid(S_AXI_HP0_rvalid),
        .S_AXI_HP0_wdata(S_AXI_HP0_wdata),
        .S_AXI_HP0_wlast(S_AXI_HP0_wlast),
        .S_AXI_HP0_wready(S_AXI_HP0_wready),
        .S_AXI_HP0_wstrb(S_AXI_HP0_wstrb),
        .S_AXI_HP0_wvalid(S_AXI_HP0_wvalid),
        .axi_aresetn(axi_aresetn),
        .fmch_iic_scl_i(fmch_iic_scl_i),
        .fmch_iic_scl_o(fmch_iic_scl_o),
        .fmch_iic_scl_t(fmch_iic_scl_t),
        .fmch_iic_sda_i(fmch_iic_sda_i),
        .fmch_iic_sda_o(fmch_iic_sda_o),
        .fmch_iic_sda_t(fmch_iic_sda_t),
        .hdmi_ctrl_o(hdmi_ctrl_o),
        .hdmi_stat_i(hdmi_stat_i),
        .pl_clk0(pl_clk0),
        .pl_clk1(pl_clk1),
        .pl_resetn0(pl_resetn0));
endmodule
