`timescale 1ns / 1ps

module tb_axi_fb_overlay;

    reg clk_axi = 1'b0;
    reg clk_vid = 1'b0;
    reg rst_axi_n = 1'b0;
    reg rst_vid_n = 1'b0;

    always #5.000 clk_axi = ~clk_axi;
    always #6.734 clk_vid = ~clk_vid;

    reg  [15:0] s_axi_awaddr  = 16'd0;
    reg         s_axi_awvalid = 1'b0;
    wire        s_axi_awready;
    reg  [31:0] s_axi_wdata   = 32'd0;
    reg  [3:0]  s_axi_wstrb   = 4'hF;
    reg         s_axi_wvalid  = 1'b0;
    wire        s_axi_wready;
    wire [1:0]  s_axi_bresp;
    wire        s_axi_bvalid;
    reg         s_axi_bready  = 1'b1;

    reg  [15:0] s_axi_araddr  = 16'd0;
    reg         s_axi_arvalid = 1'b0;
    wire        s_axi_arready;
    wire [31:0] s_axi_rdata;
    wire [1:0]  s_axi_rresp;
    wire        s_axi_rvalid;
    reg         s_axi_rready  = 1'b1;

    wire [15:0] ext_sample_out;
    wire [1:0]  ext_channel_out;
    wire        ext_valid_out, ext_active_out;
    wire        fb_enable, cursor_enable;
    wire [31:0] fb_base_addr;
    wire [11:0] cursor_x, cursor_y;
    wire        fb_active_stat, frame_toggle_stat, underrun_sticky_stat;
    wire        soft_pause_out, soft_reset_out, soft_sens_en_out;
    wire [1:0]  soft_sens_sel_out;

    axi_dataset_ctrl dut_ctrl (
        .s_axi_aclk          (clk_axi),
        .s_axi_aresetn       (rst_axi_n),
        .s_axi_awaddr        (s_axi_awaddr),
        .s_axi_awprot        (3'b000),
        .s_axi_awvalid       (s_axi_awvalid),
        .s_axi_awready       (s_axi_awready),
        .s_axi_wdata         (s_axi_wdata),
        .s_axi_wstrb         (s_axi_wstrb),
        .s_axi_wvalid        (s_axi_wvalid),
        .s_axi_wready        (s_axi_wready),
        .s_axi_bresp         (s_axi_bresp),
        .s_axi_bvalid        (s_axi_bvalid),
        .s_axi_bready        (s_axi_bready),
        .s_axi_araddr        (s_axi_araddr),
        .s_axi_arprot        (3'b000),
        .s_axi_arvalid       (s_axi_arvalid),
        .s_axi_arready       (s_axi_arready),
        .s_axi_rdata         (s_axi_rdata),
        .s_axi_rresp         (s_axi_rresp),
        .s_axi_rvalid        (s_axi_rvalid),
        .s_axi_rready        (s_axi_rready),
        .clk_proc            (clk_vid),
        .rst_n_proc          (rst_vid_n),
        .dip_sw_in           (4'b0101),
        .ext_active_out      (ext_active_out),
        .ext_sample_out      (ext_sample_out),
        .ext_channel_out     (ext_channel_out),
        .ext_valid_out       (ext_valid_out),
        .soft_pause_out      (soft_pause_out),
        .soft_reset_out      (soft_reset_out),
        .soft_sens_sel_out   (soft_sens_sel_out),
        .soft_sens_en_out    (soft_sens_en_out),
        .total_spikes_in     (32'd123),
        .count_u1_in         (32'd40),
        .count_u2_in         (32'd50),
        .count_u3_in         (32'd33),
        .ch0_spikes_in       (32'd31),
        .ch1_spikes_in       (32'd30),
        .ch2_spikes_in       (32'd32),
        .ch3_spikes_in       (32'd30),
        .rate_u1_in          (8'd12),
        .rate_u2_in          (8'd15),
        .rate_u3_in          (8'd9),
        .latency_cyc_in      (16'd32768),
        .fb_enable_out       (fb_enable),
        .cursor_enable_out   (cursor_enable),
        .fb_base_addr_out    (fb_base_addr),
        .cursor_x_out        (cursor_x),
        .cursor_y_out        (cursor_y),
        .fb_active_in        (fb_active_stat),
        .frame_toggle_in     (frame_toggle_stat),
        .underrun_sticky_in  (underrun_sticky_stat)
    );

    reg [11:0] h_cnt = 12'd0;
    reg [11:0] v_cnt = 12'd0;
    reg        vid_hsync_in = 1'b0;
    reg        vid_vsync_in = 1'b0;
    reg        vid_de_in    = 1'b0;
    wire [23:0] vid_rgb_in  = 24'h112233;

    always @(posedge clk_vid) begin
        if (!rst_vid_n) begin
            h_cnt <= 12'd0;
            v_cnt <= 12'd0;
        end else begin
            if (h_cnt == 12'd1649) begin
                h_cnt <= 12'd0;
                v_cnt <= (v_cnt == 12'd749) ? 12'd0 : (v_cnt + 12'd1);
            end else begin
                h_cnt <= h_cnt + 12'd1;
            end
        end
    end

    always @(*) begin
        vid_vsync_in = (v_cnt < 12'd5);
        vid_hsync_in = (h_cnt < 12'd40);
        vid_de_in    = (h_cnt >= 12'd260) && (h_cnt < 12'd1540) &&
                       (v_cnt >= 12'd25)  && (v_cnt < 12'd745);
    end

    wire        vid_hsync_out, vid_vsync_out, vid_de_out;
    wire [23:0] vid_rgb_out;

    wire [39:0] m_axi_araddr;
    wire [7:0]  m_axi_arlen;
    wire [2:0]  m_axi_arsize;
    wire [1:0]  m_axi_arburst;
    wire [0:0]  m_axi_arlock;
    wire [3:0]  m_axi_arcache;
    wire [2:0]  m_axi_arprot;
    wire [3:0]  m_axi_arqos;
    wire [5:0]  m_axi_arid;
    wire        m_axi_arvalid;
    reg         m_axi_arready = 1'b1;
    reg  [5:0]  m_axi_rid     = 6'd0;
    reg  [63:0] m_axi_rdata   = 64'd0;
    reg  [1:0]  m_axi_rresp   = 2'b00;
    reg         m_axi_rlast   = 1'b0;
    reg         m_axi_rvalid  = 1'b0;
    wire        m_axi_rready;

    wire [39:0] m_axi_awaddr;
    wire [7:0]  m_axi_awlen;
    wire [2:0]  m_axi_awsize;
    wire [1:0]  m_axi_awburst;
    wire [0:0]  m_axi_awlock;
    wire [3:0]  m_axi_awcache;
    wire [2:0]  m_axi_awprot;
    wire [3:0]  m_axi_awqos;
    wire [5:0]  m_axi_awid;
    wire        m_axi_awvalid;
    wire [63:0] m_axi_wdata;
    wire [7:0]  m_axi_wstrb;
    wire        m_axi_wlast;
    wire        m_axi_wvalid;
    wire        m_axi_bready;

    axi_fb_overlay dut_fb (
        .clk_vid              (clk_vid),
        .rst_n_vid            (rst_vid_n),
        .vid_hsync_in         (vid_hsync_in),
        .vid_vsync_in         (vid_vsync_in),
        .vid_de_in            (vid_de_in),
        .vid_rgb_in           (vid_rgb_in),
        .vid_hsync_out        (vid_hsync_out),
        .vid_vsync_out        (vid_vsync_out),
        .vid_de_out           (vid_de_out),
        .vid_rgb_out          (vid_rgb_out),
        .fb_enable            (fb_enable),
        .cursor_enable        (cursor_enable),
        .fb_base_addr         (fb_base_addr),
        .cursor_x             (cursor_x),
        .cursor_y             (cursor_y),
        .fb_active_stat       (fb_active_stat),
        .frame_toggle_stat    (frame_toggle_stat),
        .underrun_sticky_stat (underrun_sticky_stat),
        .m_axi_aclk           (clk_axi),
        .m_axi_aresetn        (rst_axi_n),
        .m_axi_araddr         (m_axi_araddr),
        .m_axi_arlen          (m_axi_arlen),
        .m_axi_arsize         (m_axi_arsize),
        .m_axi_arburst        (m_axi_arburst),
        .m_axi_arlock         (m_axi_arlock),
        .m_axi_arcache        (m_axi_arcache),
        .m_axi_arprot         (m_axi_arprot),
        .m_axi_arqos          (m_axi_arqos),
        .m_axi_arid           (m_axi_arid),
        .m_axi_arvalid        (m_axi_arvalid),
        .m_axi_arready        (m_axi_arready),
        .m_axi_rid            (m_axi_rid),
        .m_axi_rdata          (m_axi_rdata),
        .m_axi_rresp          (m_axi_rresp),
        .m_axi_rlast          (m_axi_rlast),
        .m_axi_rvalid         (m_axi_rvalid),
        .m_axi_rready         (m_axi_rready),
        .m_axi_awaddr         (m_axi_awaddr),
        .m_axi_awlen          (m_axi_awlen),
        .m_axi_awsize         (m_axi_awsize),
        .m_axi_awburst        (m_axi_awburst),
        .m_axi_awlock         (m_axi_awlock),
        .m_axi_awcache        (m_axi_awcache),
        .m_axi_awprot         (m_axi_awprot),
        .m_axi_awqos          (m_axi_awqos),
        .m_axi_awid           (m_axi_awid),
        .m_axi_awvalid        (m_axi_awvalid),
        .m_axi_awready        (1'b1),
        .m_axi_wdata          (m_axi_wdata),
        .m_axi_wstrb          (m_axi_wstrb),
        .m_axi_wlast          (m_axi_wlast),
        .m_axi_wvalid         (m_axi_wvalid),
        .m_axi_wready         (1'b1),
        .m_axi_bid            (6'd0),
        .m_axi_bresp          (2'b00),
        .m_axi_bvalid         (1'b0),
        .m_axi_bready         (m_axi_bready)
    );

    reg [31:0] q_addr [0:15];
    reg [7:0]  q_len  [0:15];
    reg [3:0]  q_wr = 0, q_rd = 0;
    wire       q_empty = (q_wr == q_rd);

    reg        slv_busy = 1'b0;
    reg [31:0] slv_byte_addr = 32'd0;
    reg [7:0]  slv_rem = 8'd0;

    function [15:0] synth_pixel(input [31:0] byte_addr);
        integer px_idx, py, px;
        begin
            px_idx = (byte_addr - 32'h1000_0000) >> 1;
            py = px_idx / 1280;
            px = px_idx % 1280;
            if (py >= 20 && py <= 30 && px < 20)
                synth_pixel = {1'b1, 5'd31, 5'd16, 5'd4};
            else
                synth_pixel = {1'b0, 5'd0, 5'd0, 5'd0};
        end
    endfunction

    always @(posedge clk_axi) begin
        if (!rst_axi_n) begin
            q_wr <= 0; q_rd <= 0;
            slv_busy <= 1'b0;
            m_axi_rvalid <= 1'b0;
            m_axi_rlast  <= 1'b0;
            m_axi_arready <= 1'b1;
        end else begin
            if (m_axi_arvalid && m_axi_arready) begin
                q_addr[q_wr] <= m_axi_araddr[31:0];
                q_len[q_wr]  <= m_axi_arlen;
                q_wr <= q_wr + 4'd1;
            end

            if (m_axi_rvalid && m_axi_rready) begin
                if (m_axi_rlast) begin
                    m_axi_rvalid <= 1'b0;
                    m_axi_rlast  <= 1'b0;
                    slv_busy     <= 1'b0;
                end else begin
                    slv_byte_addr <= slv_byte_addr + 32'd8;
                    slv_rem       <= slv_rem - 8'd1;
                    m_axi_rdata <= {
                        synth_pixel(slv_byte_addr + 32'd14),
                        synth_pixel(slv_byte_addr + 32'd12),
                        synth_pixel(slv_byte_addr + 32'd10),
                        synth_pixel(slv_byte_addr + 32'd8)
                    };
                    m_axi_rlast <= (slv_rem == 8'd1);
                end
            end else if (!slv_busy && !q_empty) begin
                slv_busy      <= 1'b1;
                slv_byte_addr <= q_addr[q_rd];
                slv_rem       <= q_len[q_rd];
                q_rd          <= q_rd + 4'd1;
                m_axi_rvalid  <= 1'b1;
                m_axi_rlast   <= (q_len[q_rd] == 8'd0);
                m_axi_rdata   <= {
                    synth_pixel(q_addr[q_rd] + 32'd6),
                    synth_pixel(q_addr[q_rd] + 32'd4),
                    synth_pixel(q_addr[q_rd] + 32'd2),
                    synth_pixel(q_addr[q_rd] + 32'd0)
                };
            end
        end
    end

    task axi_write(input [15:0] addr, input [31:0] data);
        begin
            @(posedge clk_axi);
            s_axi_awaddr  <= addr;
            s_axi_awvalid <= 1'b1;
            s_axi_wdata   <= data;
            s_axi_wvalid  <= 1'b1;
            wait (s_axi_awready || s_axi_wready);
            @(posedge clk_axi);
            s_axi_awvalid <= 1'b0;
            s_axi_wvalid  <= 1'b0;
            wait (s_axi_bvalid);
            @(posedge clk_axi);
        end
    endtask

    task axi_read(input [15:0] addr, output [31:0] data);
        begin
            @(posedge clk_axi);
            s_axi_araddr  <= addr;
            s_axi_arvalid <= 1'b1;
            wait (s_axi_arready);
            @(posedge clk_axi);
            s_axi_arvalid <= 1'b0;
            wait (s_axi_rvalid);
            data = s_axi_rdata;
            @(posedge clk_axi);
        end
    endtask

    reg [31:0] rdata;
    integer seen_transp_ok = 0;
    integer seen_opaque_ok = 0;
    integer seen_cur_out   = 0;
    integer seen_cur_fill  = 0;
    integer err_cnt        = 0;
    integer cur_x_d1 = 0, cur_y_d1 = 0, de_d1 = 0;
    integer active_frames  = 0;
    reg vsync_prev_tb = 1'b0;
    reg frame_y_passed_40 = 1'b0;

    always @(posedge clk_vid) begin
        if (rst_vid_n) begin
            vsync_prev_tb <= vid_vsync_in;
            if (vid_vsync_in && !vsync_prev_tb && fb_active_stat) begin
                active_frames <= active_frames + 1;
                frame_y_passed_40 <= 1'b0;
            end

            if (vid_de_in) begin
                cur_x_d1 <= h_cnt - 12'd260;
                cur_y_d1 <= v_cnt - 12'd25;
                if (active_frames >= 1 && (v_cnt - 12'd25) >= 40)
                    frame_y_passed_40 <= 1'b1;
            end else begin
                cur_x_d1 <= 0;
                cur_y_d1 <= 0;
            end
            de_d1 <= vid_de_in;

            if (active_frames >= 1 && de_d1 && vid_de_out) begin

                if (cur_y_d1 == 5 && cur_x_d1 == 50) begin
                    if (vid_rgb_out === 24'h112233) seen_transp_ok <= seen_transp_ok + 1;
                    else begin
                        $display("ERR transparent at (50,5): got %h", vid_rgb_out);
                        err_cnt <= err_cnt + 1;
                    end
                end

                if (cur_y_d1 == 25 && cur_x_d1 == 10) begin
                    if (vid_rgb_out === 24'hFF8421) seen_opaque_ok <= seen_opaque_ok + 1;
                    else begin
                        $display("ERR opaque at (10,25): got %h expected FF8421", vid_rgb_out);
                        err_cnt <= err_cnt + 1;
                    end
                end

                if (cur_y_d1 == 10 && cur_x_d1 == 100) begin
                    if (vid_rgb_out === 24'h081018) seen_cur_out <= seen_cur_out + 1;
                    else begin
                        $display("ERR cursor outline at (100,10): got %h", vid_rgb_out);
                        err_cnt <= err_cnt + 1;
                    end
                end

                if (cur_y_d1 == 12 && cur_x_d1 == 101) begin
                    if (vid_rgb_out === 24'hF4FCFF) seen_cur_fill <= seen_cur_fill + 1;
                    else begin
                        $display("ERR cursor fill at (101,12): got %h", vid_rgb_out);
                        err_cnt <= err_cnt + 1;
                    end
                end
            end
        end
    end

    initial begin
        #100;
        rst_axi_n = 1'b1;
        rst_vid_n = 1'b1;
        #200;

        axi_read(16'h002C, rdata);
        if (rdata !== 32'h4E533202) begin
            $display("ERR VERSION_ID = %h", rdata);
            err_cnt = err_cnt + 1;
        end else begin
            $display("PASS VERSION_ID = %h", rdata);
        end

        #65000;
        axi_read(16'h0040, rdata);
        if (rdata !== 32'd31) begin
            $display("ERR CH0_SPIKES = %d", rdata);
            err_cnt = err_cnt + 1;
        end else begin
            $display("PASS CH0_SPIKES = %d", rdata);
        end

        axi_write(16'h0030, 32'h1000_0000);
        axi_write(16'h0038, (16'd10 << 16) | 16'd100);
        axi_write(16'h0034, 32'h0000_00C7);

        #100;
        if (!soft_pause_out || !soft_sens_en_out || (soft_sens_sel_out !== 2'd2)) begin
            $display("ERR soft ctrls: pause=%b sens_en=%b sel=%d", soft_pause_out, soft_sens_en_out, soft_sens_sel_out);
            err_cnt = err_cnt + 1;
        end

        wait (frame_y_passed_40 == 1'b1);
        #1000;

        axi_read(16'h003C, rdata);
        $display("FB_STATUS = 0x%08x (fb_act=%b frame_tog=%b underrun=%b dip=%b)",
                 rdata, rdata[0], rdata[1], rdata[2], rdata[11:8]);

        if (rdata[2] !== 1'b0) begin
            $display("ERR underrun detected!");
            err_cnt = err_cnt + 1;
        end
        if (seen_transp_ok == 0 || seen_opaque_ok == 0 || seen_cur_out == 0 || seen_cur_fill == 0) begin
            $display("ERR pixel checks missing: transp=%0d opaque=%0d cur_out=%0d cur_fill=%0d",
                     seen_transp_ok, seen_opaque_ok, seen_cur_out, seen_cur_fill);
            err_cnt = err_cnt + 1;
        end

        if (err_cnt == 0)
            $display("=== TB_AXI_FB_OVERLAY ALL TESTS PASSED ===");
        else
            $display("=== TB_AXI_FB_OVERLAY FAILED (%0d errors) ===", err_cnt);
        $finish;
    end

endmodule
