`timescale 1ns / 1ps

module axi_dataset_ctrl #(
    parameter integer DEPTH = 4096
)(

    input  wire        s_axi_aclk,
    input  wire        s_axi_aresetn,
    input  wire [15:0] s_axi_awaddr,
    input  wire [2:0]  s_axi_awprot,
    input  wire        s_axi_awvalid,
    output reg         s_axi_awready,
    input  wire [31:0] s_axi_wdata,
    input  wire [3:0]  s_axi_wstrb,
    input  wire        s_axi_wvalid,
    output reg         s_axi_wready,
    output reg  [1:0]  s_axi_bresp,
    output reg         s_axi_bvalid,
    input  wire        s_axi_bready,
    input  wire [15:0] s_axi_araddr,
    input  wire [2:0]  s_axi_arprot,
    input  wire        s_axi_arvalid,
    output reg         s_axi_arready,
    output reg  [31:0] s_axi_rdata,
    output reg  [1:0]  s_axi_rresp,
    output reg         s_axi_rvalid,
    input  wire        s_axi_rready,

    input  wire        clk_proc,
    input  wire        rst_n_proc,
    input  wire [3:0]  dip_sw_in,
    output wire        ext_active_out,
    output reg  [15:0] ext_sample_out,
    output reg  [1:0]  ext_channel_out,
    output reg         ext_valid_out,
    output wire        soft_pause_out,
    output wire        soft_reset_out,
    output wire        soft_sens_en_out,
    output wire [1:0]  soft_sens_sel_out,

    input  wire [31:0] total_spikes_in,
    input  wire [31:0] count_u1_in,
    input  wire [31:0] count_u2_in,
    input  wire [31:0] count_u3_in,
    input  wire [31:0] ch0_spikes_in,
    input  wire [31:0] ch1_spikes_in,
    input  wire [31:0] ch2_spikes_in,
    input  wire [31:0] ch3_spikes_in,
    input  wire [7:0]  rate_u1_in,
    input  wire [7:0]  rate_u2_in,
    input  wire [7:0]  rate_u3_in,
    input  wire [15:0] latency_cyc_in,

    output wire        fb_enable_out,
    output wire        cursor_enable_out,
    output wire [31:0] fb_base_addr_out,
    output wire [11:0] cursor_x_out,
    output wire [11:0] cursor_y_out,
    input  wire        fb_active_in,
    input  wire        frame_toggle_in,
    input  wire        underrun_sticky_in
);

    localparam [31:0] VERSION_CONST = 32'h4E53_3202;

    (* ram_style = "block" *) reg [31:0] bank_a_mem [0:DEPTH-1];
    (* ram_style = "block" *) reg [31:0] bank_b_mem [0:DEPTH-1];

    reg        reg_ext_enable;
    reg        reg_ext_loop;
    reg        reg_rst_toggle;
    reg [12:0] reg_ext_len;
    reg [15:0] reg_rate_div;

    reg [31:0] reg_fb_base_addr;
    reg        reg_fb_enable;
    reg        reg_cursor_enable;
    reg        reg_soft_pause;
    reg        reg_soft_reset;
    reg [1:0]  reg_soft_sens_sel;
    reg        reg_soft_sens_en;
    reg        reg_soft_builtin;
    reg [11:0] reg_cursor_x;
    reg [11:0] reg_cursor_y;

    assign fb_enable_out     = reg_fb_enable;
    assign cursor_enable_out = reg_cursor_enable;
    assign fb_base_addr_out  = reg_fb_base_addr;
    assign cursor_x_out      = reg_cursor_x;
    assign cursor_y_out      = reg_cursor_y;

    reg        aw_latched;
    reg        w_latched;
    reg [15:0] awaddr_r;
    reg [31:0] wdata_r;

    wire       wr_fire      = (aw_latched && w_latched);
    wire [11:0] wr_word_idx = awaddr_r[13:2];
    wire        wr_is_ctrl  = (awaddr_r[15:14] == 2'b00);
    wire        wr_is_banka = (awaddr_r[15:14] == 2'b01);
    wire        wr_is_bankb = (awaddr_r[15:14] == 2'b10);

    always @(posedge s_axi_aclk) begin
        if (!s_axi_aresetn) begin
            s_axi_awready  <= 1'b0;
            s_axi_wready   <= 1'b0;
            s_axi_bvalid   <= 1'b0;
            s_axi_bresp    <= 2'b00;
            aw_latched     <= 1'b0;
            w_latched      <= 1'b0;
            awaddr_r       <= 16'd0;
            wdata_r        <= 32'd0;
            reg_ext_enable    <= 1'b0;
            reg_ext_loop      <= 1'b1;
            reg_rst_toggle    <= 1'b0;
            reg_ext_len       <= 13'd4096;
            reg_rate_div      <= 16'd4950;
            reg_fb_base_addr  <= 32'd0;
            reg_fb_enable     <= 1'b0;
            reg_cursor_enable <= 1'b0;
            reg_soft_pause    <= 1'b0;
            reg_soft_reset    <= 1'b0;
            reg_soft_sens_sel <= 2'b00;
            reg_soft_sens_en  <= 1'b0;
            reg_soft_builtin  <= 1'b0;
            reg_cursor_x      <= 12'd640;
            reg_cursor_y      <= 12'd360;
        end else begin
            s_axi_awready <= (!aw_latched && !s_axi_bvalid && s_axi_awvalid);
            s_axi_wready  <= (!w_latched  && !s_axi_bvalid && s_axi_wvalid);

            if (s_axi_awvalid && s_axi_awready) begin
                awaddr_r   <= s_axi_awaddr;
                aw_latched <= 1'b1;
            end
            if (s_axi_wvalid && s_axi_wready) begin
                wdata_r   <= s_axi_wdata;
                w_latched <= 1'b1;
            end

            if (wr_fire) begin
                aw_latched   <= 1'b0;
                w_latched    <= 1'b0;
                s_axi_bvalid <= 1'b1;
                s_axi_bresp  <= 2'b00;

                if (wr_is_banka) begin
                    bank_a_mem[wr_word_idx] <= wdata_r;
                end else if (wr_is_bankb) begin
                    bank_b_mem[wr_word_idx] <= wdata_r;
                end else if (wr_is_ctrl) begin
                    case (awaddr_r[7:2])
                        6'h00: begin
                            reg_ext_enable <= wdata_r[0];
                            reg_ext_loop   <= wdata_r[1];
                            if (wdata_r[2]) reg_rst_toggle <= ~reg_rst_toggle;
                        end
                        6'h01: reg_ext_len  <= (wdata_r[12:0] == 13'd0) ? 13'd1 :
                                               (wdata_r[12:0] > 13'd4096) ? 13'd4096 : wdata_r[12:0];
                        6'h02: reg_rate_div <= (wdata_r[15:0] < 16'd300) ? 16'd300 : wdata_r[15:0];
                        6'h0C: reg_fb_base_addr <= wdata_r;
                        6'h0D: begin
                            reg_fb_enable     <= wdata_r[0];
                            reg_cursor_enable <= wdata_r[1];
                            reg_soft_pause    <= wdata_r[2];
                            reg_soft_reset    <= wdata_r[3];
                            reg_soft_sens_sel <= wdata_r[6:5];
                            reg_soft_sens_en  <= wdata_r[7];
                            reg_soft_builtin  <= wdata_r[8];
                        end
                        6'h0E: begin
                            reg_cursor_x <= (wdata_r[11:0]  > 12'd1279) ? 12'd1279 : wdata_r[11:0];
                            reg_cursor_y <= (wdata_r[27:16] > 12'd719)  ? 12'd719  : wdata_r[27:16];
                        end
                        default: ;
                    endcase
                end
            end else if (s_axi_bvalid && s_axi_bready) begin
                s_axi_bvalid <= 1'b0;
            end
        end
    end

    reg [11:0] proc_snap_div;
    reg        proc_snap_toggle;
    reg [12:0] proc_rd_idx;
    reg        proc_ext_active;

    reg [12:0] hold_rd_idx;
    reg        hold_ext_active;
    reg [31:0] hold_total, hold_u1, hold_u2, hold_u3, hold_rates, hold_lat;
    reg [31:0] hold_ch0, hold_ch1, hold_ch2, hold_ch3;

    always @(posedge clk_proc or negedge rst_n_proc) begin
        if (!rst_n_proc) begin
            proc_snap_div    <= 12'd0;
            proc_snap_toggle <= 1'b0;
            hold_rd_idx      <= 13'd0;
            hold_ext_active  <= 1'b0;
            hold_total       <= 32'd0;
            hold_u1          <= 32'd0;
            hold_u2          <= 32'd0;
            hold_u3          <= 32'd0;
            hold_rates       <= 32'd0;
            hold_lat         <= 32'd0;
            hold_ch0         <= 32'd0;
            hold_ch1         <= 32'd0;
            hold_ch2         <= 32'd0;
            hold_ch3         <= 32'd0;
        end else begin
            proc_snap_div <= proc_snap_div + 12'd1;
            if (proc_snap_div == 12'd4095) begin
                hold_rd_idx      <= proc_rd_idx;
                hold_ext_active  <= proc_ext_active;
                hold_total       <= total_spikes_in;
                hold_u1          <= count_u1_in;
                hold_u2          <= count_u2_in;
                hold_u3          <= count_u3_in;
                hold_rates       <= {8'd0, rate_u3_in, rate_u2_in, rate_u1_in};
                hold_lat         <= {16'd0, latency_cyc_in};
                hold_ch0         <= ch0_spikes_in;
                hold_ch1         <= ch1_spikes_in;
                hold_ch2         <= ch2_spikes_in;
                hold_ch3         <= ch3_spikes_in;
                proc_snap_toggle <= ~proc_snap_toggle;
            end
        end
    end

    (* ASYNC_REG = "TRUE" *) reg snap_sync1, snap_sync2, snap_sync3;
    (* ASYNC_REG = "TRUE" *) reg [3:0] dip_axi_s1, dip_axi_s2;
    reg [12:0] axi_rd_idx;
    reg        axi_ext_active;
    reg [31:0] axi_total, axi_u1, axi_u2, axi_u3, axi_rates, axi_lat;
    reg [31:0] axi_ch0, axi_ch1, axi_ch2, axi_ch3;

    always @(posedge s_axi_aclk) begin
        if (!s_axi_aresetn) begin
            snap_sync1     <= 1'b0;
            snap_sync2     <= 1'b0;
            snap_sync3     <= 1'b0;
            dip_axi_s1     <= 4'd0;
            dip_axi_s2     <= 4'd0;
            axi_rd_idx     <= 13'd0;
            axi_ext_active <= 1'b0;
            axi_total      <= 32'd0;
            axi_u1         <= 32'd0;
            axi_u2         <= 32'd0;
            axi_u3         <= 32'd0;
            axi_rates      <= 32'd0;
            axi_lat        <= 32'd0;
            axi_ch0        <= 32'd0;
            axi_ch1        <= 32'd0;
            axi_ch2        <= 32'd0;
            axi_ch3        <= 32'd0;
        end else begin
            snap_sync1 <= proc_snap_toggle;
            snap_sync2 <= snap_sync1;
            snap_sync3 <= snap_sync2;
            dip_axi_s1 <= dip_sw_in;
            dip_axi_s2 <= dip_axi_s1;
            if (snap_sync2 ^ snap_sync3) begin
                axi_rd_idx     <= hold_rd_idx;
                axi_ext_active <= hold_ext_active;
                axi_total      <= hold_total;
                axi_u1         <= hold_u1;
                axi_u2         <= hold_u2;
                axi_u3         <= hold_u3;
                axi_rates      <= hold_rates;
                axi_lat        <= hold_lat;
                axi_ch0        <= hold_ch0;
                axi_ch1        <= hold_ch1;
                axi_ch2        <= hold_ch2;
                axi_ch3        <= hold_ch3;
            end
        end
    end

    wire [1:0] axi_eff_sens = reg_soft_sens_en ? reg_soft_sens_sel : dip_axi_s2[2:1];

    reg        rd_pending;
    reg [15:0] araddr_r;
    reg [31:0] bank_a_axi_rdata, bank_b_axi_rdata;

    always @(posedge s_axi_aclk) begin
        if (!s_axi_aresetn) begin
            s_axi_arready    <= 1'b0;
            s_axi_rvalid     <= 1'b0;
            s_axi_rresp      <= 2'b00;
            s_axi_rdata      <= 32'd0;
            rd_pending       <= 1'b0;
            araddr_r         <= 16'd0;
            bank_a_axi_rdata <= 32'd0;
            bank_b_axi_rdata <= 32'd0;
        end else begin
            s_axi_arready <= (!rd_pending && !s_axi_rvalid && s_axi_arvalid);

            if (s_axi_arvalid && s_axi_arready) begin
                araddr_r         <= s_axi_araddr;
                rd_pending       <= 1'b1;
                bank_a_axi_rdata <= bank_a_mem[s_axi_araddr[13:2]];
                bank_b_axi_rdata <= bank_b_mem[s_axi_araddr[13:2]];
            end else if (rd_pending) begin
                rd_pending   <= 1'b0;
                s_axi_rvalid <= 1'b1;
                s_axi_rresp  <= 2'b00;
                if (araddr_r[15:14] == 2'b01) begin
                    s_axi_rdata <= bank_a_axi_rdata;
                end else if (araddr_r[15:14] == 2'b10) begin
                    s_axi_rdata <= bank_b_axi_rdata;
                end else if (araddr_r[15:14] == 2'b00) begin
                    case (araddr_r[7:2])
                        6'h00: s_axi_rdata <= {30'd0, reg_ext_loop, reg_ext_enable};
                        6'h01: s_axi_rdata <= {19'd0, reg_ext_len};
                        6'h02: s_axi_rdata <= {16'd0, reg_rate_div};
                        6'h04: s_axi_rdata <= {15'd0, axi_ext_active, 3'd0, axi_rd_idx};
                        6'h05: s_axi_rdata <= axi_total;
                        6'h06: s_axi_rdata <= axi_u1;
                        6'h07: s_axi_rdata <= axi_u2;
                        6'h08: s_axi_rdata <= axi_u3;
                        6'h09: s_axi_rdata <= axi_rates;
                        6'h0A: s_axi_rdata <= axi_lat;
                        6'h0B: s_axi_rdata <= VERSION_CONST;
                        6'h0C: s_axi_rdata <= reg_fb_base_addr;
                        6'h0D: s_axi_rdata <= {23'd0, reg_soft_builtin, reg_soft_sens_en, reg_soft_sens_sel,
                                               1'b0, reg_soft_reset, reg_soft_pause, reg_cursor_enable, reg_fb_enable};
                        6'h0E: s_axi_rdata <= {4'd0, reg_cursor_y, 4'd0, reg_cursor_x};
                        6'h0F: s_axi_rdata <= {20'd0, dip_axi_s2, 1'b0, axi_eff_sens, axi_ext_active,
                                               reg_soft_pause, underrun_sticky_in, frame_toggle_in, fb_active_in};
                        6'h10: s_axi_rdata <= axi_ch0;
                        6'h11: s_axi_rdata <= axi_ch1;
                        6'h12: s_axi_rdata <= axi_ch2;
                        6'h13: s_axi_rdata <= axi_ch3;
                        default: s_axi_rdata <= 32'd0;
                    endcase
                end else begin
                    s_axi_rdata <= 32'd0;
                end
            end else if (s_axi_rvalid && s_axi_rready) begin
                s_axi_rvalid <= 1'b0;
            end
        end
    end

    (* ASYNC_REG = "TRUE" *) reg        ext_en_s1, ext_en_s2;
    (* ASYNC_REG = "TRUE" *) reg        ext_lp_s1, ext_lp_s2;
    (* ASYNC_REG = "TRUE" *) reg        rst_tg_s1, rst_tg_s2, rst_tg_s3;
    (* ASYNC_REG = "TRUE" *) reg        sw_frc_s1, sw_frc_s2;
    (* ASYNC_REG = "TRUE" *) reg [12:0] ext_len_s1, ext_len_s2;
    (* ASYNC_REG = "TRUE" *) reg [15:0] rate_div_s1, rate_div_s2;
    (* ASYNC_REG = "TRUE" *) reg        s_pause_s1, s_pause_s2;
    (* ASYNC_REG = "TRUE" *) reg        s_rst_s1,   s_rst_s2;
    (* ASYNC_REG = "TRUE" *) reg        s_sen_en1,  s_sen_en2;
    (* ASYNC_REG = "TRUE" *) reg [1:0]  s_sen_v1,   s_sen_v2;
    (* ASYNC_REG = "TRUE" *) reg        s_bin_s1,   s_bin_s2;

    always @(posedge clk_proc or negedge rst_n_proc) begin
        if (!rst_n_proc) begin
            ext_en_s1   <= 1'b0; ext_en_s2   <= 1'b0;
            ext_lp_s1   <= 1'b1; ext_lp_s2   <= 1'b1;
            rst_tg_s1   <= 1'b0; rst_tg_s2   <= 1'b0; rst_tg_s3 <= 1'b0;
            sw_frc_s1   <= 1'b0; sw_frc_s2   <= 1'b0;
            ext_len_s1  <= 13'd4096; ext_len_s2  <= 13'd4096;
            rate_div_s1 <= 16'd4950; rate_div_s2 <= 16'd4950;
            s_pause_s1  <= 1'b0; s_pause_s2  <= 1'b0;
            s_rst_s1    <= 1'b0; s_rst_s2    <= 1'b0;
            s_sen_en1   <= 1'b0; s_sen_en2   <= 1'b0;
            s_sen_v1    <= 2'd0; s_sen_v2    <= 2'd0;
            s_bin_s1    <= 1'b0; s_bin_s2    <= 1'b0;
        end else begin
            ext_en_s1   <= reg_ext_enable;    ext_en_s2   <= ext_en_s1;
            ext_lp_s1   <= reg_ext_loop;      ext_lp_s2   <= ext_lp_s1;
            rst_tg_s1   <= reg_rst_toggle;    rst_tg_s2   <= rst_tg_s1; rst_tg_s3 <= rst_tg_s2;
            sw_frc_s1   <= dip_sw_in[0];      sw_frc_s2   <= sw_frc_s1;
            ext_len_s1  <= reg_ext_len;       ext_len_s2  <= ext_len_s1;
            rate_div_s1 <= reg_rate_div;      rate_div_s2 <= rate_div_s1;
            s_pause_s1  <= reg_soft_pause;    s_pause_s2  <= s_pause_s1;
            s_rst_s1    <= reg_soft_reset;    s_rst_s2    <= s_rst_s1;
            s_sen_en1   <= reg_soft_sens_en;  s_sen_en2   <= s_sen_en1;
            s_sen_v1    <= reg_soft_sens_sel; s_sen_v2    <= s_sen_v1;
            s_bin_s1    <= reg_soft_builtin;  s_bin_s2    <= s_bin_s1;
        end
    end

    wire ptr_reset_pulse = (rst_tg_s2 ^ rst_tg_s3);
    assign ext_active_out   = ext_en_s2 && !sw_frc_s2 && !s_bin_s2;
    assign soft_pause_out   = s_pause_s2;
    assign soft_reset_out   = s_rst_s2;
    assign soft_sens_en_out = s_sen_en2;
    assign soft_sens_sel_out= s_sen_v2;

    reg [15:0] div_cnt;
    reg [31:0] br_a_word, br_b_word;
    reg        br_rd_wait;
    reg        seq_active;
    reg [1:0]  ch_seq;
    reg [5:0]  ch_gap;
    reg        done_oneshot;

    always @(posedge clk_proc or negedge rst_n_proc) begin
        if (!rst_n_proc) begin
            proc_ext_active <= 1'b0;
            proc_rd_idx     <= 13'd0;
            div_cnt         <= 16'd0;
            br_a_word       <= 32'd0;
            br_b_word       <= 32'd0;
            br_rd_wait      <= 1'b0;
            seq_active      <= 1'b0;
            ch_seq          <= 2'd0;
            ch_gap          <= 6'd0;
            done_oneshot    <= 1'b0;
            ext_sample_out  <= 16'd0;
            ext_channel_out <= 2'd0;
            ext_valid_out   <= 1'b0;
        end else begin
            proc_ext_active <= ext_active_out;
            ext_valid_out   <= 1'b0;

            if (!ext_active_out || ptr_reset_pulse) begin
                proc_rd_idx  <= 13'd0;
                div_cnt      <= 16'd0;
                br_rd_wait   <= 1'b0;
                seq_active   <= 1'b0;
                done_oneshot <= 1'b0;
            end else if (!s_pause_s2) begin
                if (div_cnt >= rate_div_s2 - 16'd1) begin
                    div_cnt <= 16'd0;
                    if (!done_oneshot) begin
                        br_a_word  <= bank_a_mem[proc_rd_idx[11:0]];
                        br_b_word  <= bank_b_mem[proc_rd_idx[11:0]];
                        br_rd_wait <= 1'b1;

                        if (proc_rd_idx + 13'd1 >= ext_len_s2) begin
                            if (ext_lp_s2) proc_rd_idx <= 13'd0;
                            else           done_oneshot <= 1'b1;
                        end else begin
                            proc_rd_idx <= proc_rd_idx + 13'd1;
                        end
                    end
                end else begin
                    div_cnt <= div_cnt + 16'd1;
                end

                if (br_rd_wait) begin
                    br_rd_wait      <= 1'b0;
                    seq_active      <= 1'b1;
                    ch_seq          <= 2'd0;
                    ch_gap          <= 6'd0;
                    ext_sample_out  <= br_a_word[15:0];
                    ext_channel_out <= 2'd0;
                    ext_valid_out   <= 1'b1;
                end else if (seq_active) begin
                    if (ch_gap == 6'd63) begin
                        ch_gap <= 6'd0;
                        if (ch_seq == 2'd3) begin
                            seq_active <= 1'b0;
                        end else begin
                            ch_seq          <= ch_seq + 2'd1;
                            ext_channel_out <= ch_seq + 2'd1;
                            ext_valid_out   <= 1'b1;
                            case (ch_seq + 2'd1)
                                2'd1:    ext_sample_out <= br_a_word[31:16];
                                2'd2:    ext_sample_out <= br_b_word[15:0];
                                2'd3:    ext_sample_out <= br_b_word[31:16];
                                default: ext_sample_out <= br_a_word[15:0];
                            endcase
                        end
                    end else begin
                        ch_gap <= ch_gap + 6'd1;
                    end
                end
            end
        end
    end

endmodule
