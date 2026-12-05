`timescale 1ns / 1ps

module spike_gen #(
    parameter CLK_FREQ       = 150_000_000,
    parameter SAMPLE_RATE    = 30_000,
    parameter NUM_CHANNELS   = 4,
    parameter SPIKE_LEN      = 32,
    parameter NUM_NEURON_TYPES = 3,
    parameter DATA_WIDTH     = 16
)(
    input  wire                    clk,
    input  wire                    rst_n,

    output reg  [DATA_WIDTH-1:0]   sample_out,
    output reg  [1:0]              channel_id,
    output reg                     data_valid,

    output wire [3:0]              spike_active
);

    localparam DIVIDER       = CLK_FREQ / SAMPLE_RATE;
    localparam DIV_WIDTH     = $clog2(DIVIDER);

    reg [DIV_WIDTH-1:0] clk_div;
    reg                 sample_tick;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            clk_div    <= 0;
            sample_tick <= 1'b0;
        end else begin
            if (clk_div == DIVIDER - 1) begin
                clk_div    <= 0;
                sample_tick <= 1'b1;
            end else begin
                clk_div    <= clk_div + 1;
                sample_tick <= 1'b0;
            end
        end
    end

    reg [2:0] ch_seq;
    reg       seq_active;
    reg [5:0] ch_gap;
    reg       emit_sample;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            ch_seq      <= 3'd4;
            seq_active  <= 1'b0;
            ch_gap      <= 6'd0;
            emit_sample <= 1'b0;
        end else begin
            emit_sample <= 1'b0;
            if (sample_tick) begin
                ch_seq      <= 3'd0;
                seq_active  <= 1'b1;
                ch_gap      <= 6'd0;
                emit_sample <= 1'b1;
            end else if (seq_active) begin
                if (ch_gap == 6'd63) begin
                    ch_gap <= 6'd0;
                    if (ch_seq == 3'd3) begin
                        ch_seq     <= 3'd4;
                        seq_active <= 1'b0;
                    end else begin
                        ch_seq      <= ch_seq + 1'b1;
                        emit_sample <= 1'b1;
                    end
                end else begin
                    ch_gap <= ch_gap + 1'b1;
                end
            end
        end
    end

    reg signed [DATA_WIDTH-1:0] spike_rom_0 [0:SPIKE_LEN-1];
    reg signed [DATA_WIDTH-1:0] spike_rom_1 [0:SPIKE_LEN-1];
    reg signed [DATA_WIDTH-1:0] spike_rom_2 [0:SPIKE_LEN-1];

    initial begin

        spike_rom_0[ 0] =  16'sd0;
        spike_rom_0[ 1] =  16'sd50;
        spike_rom_0[ 2] =  16'sd180;
        spike_rom_0[ 3] =  16'sd520;
        spike_rom_0[ 4] =  16'sd1200;
        spike_rom_0[ 5] =  16'sd2800;
        spike_rom_0[ 6] =  16'sd5500;
        spike_rom_0[ 7] =  16'sd9000;
        spike_rom_0[ 8] =  16'sd12000;
        spike_rom_0[ 9] =  16'sd8500;
        spike_rom_0[10] =  16'sd4000;
        spike_rom_0[11] =  16'sd800;
        spike_rom_0[12] = -16'sd2000;
        spike_rom_0[13] = -16'sd3500;
        spike_rom_0[14] = -16'sd3000;
        spike_rom_0[15] = -16'sd2000;
        spike_rom_0[16] = -16'sd1200;
        spike_rom_0[17] = -16'sd600;
        spike_rom_0[18] = -16'sd250;
        spike_rom_0[19] = -16'sd80;
        spike_rom_0[20] =  16'sd0;
        spike_rom_0[21] =  16'sd0;
        spike_rom_0[22] =  16'sd0;
        spike_rom_0[23] =  16'sd0;
        spike_rom_0[24] =  16'sd0;
        spike_rom_0[25] =  16'sd0;
        spike_rom_0[26] =  16'sd0;
        spike_rom_0[27] =  16'sd0;
        spike_rom_0[28] =  16'sd0;
        spike_rom_0[29] =  16'sd0;
        spike_rom_0[30] =  16'sd0;
        spike_rom_0[31] =  16'sd0;

        spike_rom_1[ 0] =  16'sd0;
        spike_rom_1[ 1] =  16'sd30;
        spike_rom_1[ 2] =  16'sd100;
        spike_rom_1[ 3] =  16'sd280;
        spike_rom_1[ 4] =  16'sd700;
        spike_rom_1[ 5] =  16'sd1500;
        spike_rom_1[ 6] =  16'sd3200;
        spike_rom_1[ 7] =  16'sd5800;
        spike_rom_1[ 8] =  16'sd8500;
        spike_rom_1[ 9] =  16'sd10000;
        spike_rom_1[10] =  16'sd9200;
        spike_rom_1[11] =  16'sd7000;
        spike_rom_1[12] =  16'sd4200;
        spike_rom_1[13] =  16'sd1800;
        spike_rom_1[14] =  16'sd200;
        spike_rom_1[15] = -16'sd1500;
        spike_rom_1[16] = -16'sd2800;
        spike_rom_1[17] = -16'sd3500;
        spike_rom_1[18] = -16'sd3800;
        spike_rom_1[19] = -16'sd3500;
        spike_rom_1[20] = -16'sd3000;
        spike_rom_1[21] = -16'sd2400;
        spike_rom_1[22] = -16'sd1800;
        spike_rom_1[23] = -16'sd1200;
        spike_rom_1[24] = -16'sd700;
        spike_rom_1[25] = -16'sd350;
        spike_rom_1[26] = -16'sd150;
        spike_rom_1[27] = -16'sd50;
        spike_rom_1[28] =  16'sd0;
        spike_rom_1[29] =  16'sd0;
        spike_rom_1[30] =  16'sd0;
        spike_rom_1[31] =  16'sd0;

        spike_rom_2[ 0] =  16'sd0;
        spike_rom_2[ 1] = -16'sd100;
        spike_rom_2[ 2] = -16'sd350;
        spike_rom_2[ 3] = -16'sd800;
        spike_rom_2[ 4] = -16'sd1800;
        spike_rom_2[ 5] = -16'sd3500;
        spike_rom_2[ 6] = -16'sd5000;
        spike_rom_2[ 7] = -16'sd4200;
        spike_rom_2[ 8] = -16'sd2500;
        spike_rom_2[ 9] = -16'sd500;
        spike_rom_2[10] =  16'sd2000;
        spike_rom_2[11] =  16'sd5000;
        spike_rom_2[12] =  16'sd8000;
        spike_rom_2[13] =  16'sd10500;
        spike_rom_2[14] =  16'sd9500;
        spike_rom_2[15] =  16'sd7000;
        spike_rom_2[16] =  16'sd4000;
        spike_rom_2[17] =  16'sd1800;
        spike_rom_2[18] =  16'sd500;
        spike_rom_2[19] = -16'sd200;
        spike_rom_2[20] = -16'sd500;
        spike_rom_2[21] = -16'sd400;
        spike_rom_2[22] = -16'sd200;
        spike_rom_2[23] = -16'sd80;
        spike_rom_2[24] =  16'sd0;
        spike_rom_2[25] =  16'sd0;
        spike_rom_2[26] =  16'sd0;
        spike_rom_2[27] =  16'sd0;
        spike_rom_2[28] =  16'sd0;
        spike_rom_2[29] =  16'sd0;
        spike_rom_2[30] =  16'sd0;
        spike_rom_2[31] =  16'sd0;
    end

    reg [31:0] lfsr [0:NUM_CHANNELS-1];
    wire [31:0] lfsr_next [0:NUM_CHANNELS-1];

    genvar gi;
    generate
        for (gi = 0; gi < NUM_CHANNELS; gi = gi + 1) begin : gen_lfsr_fb
            assign lfsr_next[gi] = {lfsr[gi][30:0],
                                     lfsr[gi][31] ^ lfsr[gi][21] ^ lfsr[gi][1] ^ lfsr[gi][0]};
        end
    endgenerate

    initial begin
        lfsr[0] = 32'hDEAD_BEEF;
        lfsr[1] = 32'hCAFE_BABE;
        lfsr[2] = 32'h1234_5678;
        lfsr[3] = 32'hFEED_FACE;
    end

    integer li;
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            lfsr[0] <= 32'hDEAD_BEEF;
            lfsr[1] <= 32'hCAFE_BABE;
            lfsr[2] <= 32'h1234_5678;
            lfsr[3] <= 32'hFEED_FACE;
        end else if (sample_tick) begin
            for (li = 0; li < NUM_CHANNELS; li = li + 1)
                lfsr[li] <= lfsr_next[li];
        end
    end

    localparam ST_IDLE    = 1'b0;
    localparam ST_PLAYING = 1'b1;

    reg        state       [0:NUM_CHANNELS-1];
    reg [11:0] isi_counter [0:NUM_CHANNELS-1];
    reg [11:0] isi_target  [0:NUM_CHANNELS-1];
    reg [4:0]  wf_index    [0:NUM_CHANNELS-1];
    reg [1:0]  neuron_type [0:NUM_CHANNELS-1];

    reg signed [DATA_WIDTH-1:0] amplitude_scale [0:NUM_CHANNELS-1];
    initial begin
        amplitude_scale[0] = 16'sd256;
        amplitude_scale[1] = 16'sd200;
        amplitude_scale[2] = 16'sd300;
        amplitude_scale[3] = 16'sd180;
    end

    assign spike_active[0] = (state[0] == ST_PLAYING);
    assign spike_active[1] = (state[1] == ST_PLAYING);
    assign spike_active[2] = (state[2] == ST_PLAYING);
    assign spike_active[3] = (state[3] == ST_PLAYING);

    integer ci;
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            for (ci = 0; ci < NUM_CHANNELS; ci = ci + 1) begin
                state[ci]       <= ST_IDLE;
                isi_counter[ci] <= 12'd0;

                isi_target[ci]  <= 12'd40 + (ci[1:0] * 12'd25);
                wf_index[ci]    <= 5'd0;
                neuron_type[ci] <= ci[1:0] % 2'd3;
            end
        end else if (sample_tick) begin
            for (ci = 0; ci < NUM_CHANNELS; ci = ci + 1) begin
                case (state[ci])
                    ST_IDLE: begin
                        if (isi_counter[ci] >= isi_target[ci]) begin

                            state[ci]       <= ST_PLAYING;
                            wf_index[ci]    <= 5'd0;
                            isi_counter[ci] <= 12'd0;

                            neuron_type[ci] <= (lfsr[ci][3:2] == 2'b11) ? 2'd2 :
                                               (lfsr[ci][3:2] == 2'b10) ? 2'd1 : 2'd0;

                            isi_target[ci]  <= 12'd500 + {1'b0, lfsr[ci][10:0]};
                        end else begin
                            isi_counter[ci] <= isi_counter[ci] + 1;
                        end
                    end
                    ST_PLAYING: begin
                        if (wf_index[ci] == 5'd31) begin
                            state[ci] <= ST_IDLE;
                        end
                        wf_index[ci] <= wf_index[ci] + 1;
                    end
                endcase
            end
        end
    end

    reg signed [DATA_WIDTH-1:0] spike_sample;
    reg signed [DATA_WIDTH-1:0] noise_val;
    reg signed [DATA_WIDTH+1:0] combined;

    reg signed [DATA_WIDTH-1:0] rom_out;
    always @(*) begin
        case (neuron_type[ch_seq[1:0]])
            2'd0: rom_out = spike_rom_0[wf_index[ch_seq[1:0]]];
            2'd1: rom_out = spike_rom_1[wf_index[ch_seq[1:0]]];
            2'd2: rom_out = spike_rom_2[wf_index[ch_seq[1:0]]];
            default: rom_out = 16'sd0;
        endcase
    end

    wire signed [DATA_WIDTH-1:0] noise_raw;
    assign noise_raw = {{6{lfsr[ch_seq[1:0]][9]}}, lfsr[ch_seq[1:0]][9:0]};

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            sample_out <= 16'd0;
            channel_id <= 2'd0;
            data_valid <= 1'b0;
        end else begin
            data_valid <= 1'b0;
            if (emit_sample) begin
                data_valid <= 1'b1;
                channel_id <= ch_seq[1:0];

                if (state[ch_seq[1:0]] == ST_PLAYING) begin
                    combined = $signed(rom_out) + $signed(noise_raw);

                    if (combined > 18'sd32767)
                        sample_out <= 16'sd32767;
                    else if (combined < -18'sd32768)
                        sample_out <= -16'sd32768;
                    else
                        sample_out <= combined[DATA_WIDTH-1:0];
                end else begin

                    sample_out <= noise_raw;
                end
            end
        end
    end

endmodule
