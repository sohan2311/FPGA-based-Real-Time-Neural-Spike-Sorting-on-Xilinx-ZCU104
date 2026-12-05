`timescale 1ns / 1ps

module waveform_buffer #(
    parameter DATA_WIDTH    = 16,
    parameter NUM_CHANNELS  = 4,
    parameter SPIKE_LEN     = 32,
    parameter PRE_SAMPLES   = 8,
    parameter POST_SAMPLES  = 24
)(
    input  wire                    clk,
    input  wire                    rst_n,

    input  wire [DATA_WIDTH-1:0]   data_in,
    input  wire [1:0]              channel_in,
    input  wire                    data_valid_in,
    input  wire                    spike_detected,
    input  wire [DATA_WIDTH-1:0]   spike_amplitude,

    output reg  [DATA_WIDTH-1:0]   wf_sample_out,
    output reg  [4:0]              wf_sample_idx,
    output reg  [1:0]              wf_channel,
    output reg                     wf_valid,
    output reg                     wf_last,
    output reg  [DATA_WIDTH-1:0]   wf_amplitude
);

    localparam BUF_DEPTH  = 64;
    localparam BUF_AW     = 6;
    localparam MEM_DEPTH  = NUM_CHANNELS * BUF_DEPTH;
    localparam MEM_AW     = 8;

    reg signed [DATA_WIDTH-1:0] circ_buf [0:MEM_DEPTH-1];
    reg [BUF_AW-1:0] wr_ptr [0:NUM_CHANNELS-1];

    localparam CAP_IDLE     = 2'd0;
    localparam CAP_COLLECT  = 2'd1;
    localparam CAP_READOUT  = 2'd2;

    reg [1:0]  cap_state   [0:NUM_CHANNELS-1];
    reg [5:0]  post_cnt    [0:NUM_CHANNELS-1];
    reg [BUF_AW-1:0] trig_ptr [0:NUM_CHANNELS-1];
    reg [DATA_WIDTH-1:0] cap_amplitude [0:NUM_CHANNELS-1];

    reg [2:0]  readout_state;
    reg [1:0]  readout_ch;
    reg [4:0]  readout_idx;
    reg [BUF_AW-1:0] readout_base;
    reg [DATA_WIDTH-1:0] readout_amp;

    reg        readout_pending [0:NUM_CHANNELS-1];

    integer ji;
    initial begin
        for (ji = 0; ji < MEM_DEPTH; ji = ji + 1)
            circ_buf[ji] = 0;
        for (ji = 0; ji < NUM_CHANNELS; ji = ji + 1) begin
            wr_ptr[ji]          = 0;
            cap_state[ji]       = CAP_IDLE;
            post_cnt[ji]        = 0;
            trig_ptr[ji]        = 0;
            cap_amplitude[ji]   = 0;
            readout_pending[ji] = 1'b0;
        end
    end

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            wr_ptr[0] <= 0; wr_ptr[1] <= 0;
            wr_ptr[2] <= 0; wr_ptr[3] <= 0;
        end else if (data_valid_in) begin
            circ_buf[{channel_in, wr_ptr[channel_in]}] <= data_in;
            wr_ptr[channel_in] <= wr_ptr[channel_in] + 1;
        end
    end

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            for (ji = 0; ji < NUM_CHANNELS; ji = ji + 1) begin
                cap_state[ji]       <= CAP_IDLE;
                post_cnt[ji]        <= 0;
                trig_ptr[ji]        <= 0;
                cap_amplitude[ji]   <= 0;
                readout_pending[ji] <= 1'b0;
            end
        end else begin

            if (data_valid_in) begin
                case (cap_state[channel_in])
                    CAP_IDLE: begin
                        if (spike_detected) begin
                            trig_ptr[channel_in]      <= wr_ptr[channel_in];
                            cap_amplitude[channel_in] <= spike_amplitude;
                            post_cnt[channel_in]      <= 0;
                            cap_state[channel_in]     <= CAP_COLLECT;
                        end
                    end
                    CAP_COLLECT: begin
                        post_cnt[channel_in] <= post_cnt[channel_in] + 1;
                        if (post_cnt[channel_in] == POST_SAMPLES - 1) begin

                            readout_pending[channel_in] <= 1'b1;
                            cap_state[channel_in]       <= CAP_IDLE;
                        end
                    end
                endcase
            end

            if (readout_state == 3'd1) begin
                readout_pending[readout_ch] <= 1'b0;
            end
        end
    end

    localparam RD_IDLE   = 3'd0;
    localparam RD_START  = 3'd1;
    localparam RD_READ   = 3'd2;
    localparam RD_DONE   = 3'd3;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            readout_state <= RD_IDLE;
            readout_ch    <= 0;
            readout_idx   <= 0;
            readout_base  <= 0;
            readout_amp   <= 0;
            wf_sample_out <= 0;
            wf_sample_idx <= 0;
            wf_channel    <= 0;
            wf_valid      <= 1'b0;
            wf_last       <= 1'b0;
            wf_amplitude  <= 0;
        end else begin
            wf_valid <= 1'b0;
            wf_last  <= 1'b0;

            case (readout_state)
                RD_IDLE: begin

                    if (readout_pending[0])      readout_ch <= 2'd0;
                    else if (readout_pending[1]) readout_ch <= 2'd1;
                    else if (readout_pending[2]) readout_ch <= 2'd2;
                    else if (readout_pending[3]) readout_ch <= 2'd3;

                    if (readout_pending[0] || readout_pending[1] ||
                        readout_pending[2] || readout_pending[3]) begin
                        readout_state <= RD_START;
                    end
                end

                RD_START: begin

                    readout_base  <= (trig_ptr[readout_ch] - PRE_SAMPLES) & {BUF_AW{1'b1}};
                    readout_amp   <= cap_amplitude[readout_ch];
                    readout_idx   <= 0;
                    readout_state <= RD_READ;
                end

                RD_READ: begin

                    wf_valid      <= 1'b1;
                    wf_channel    <= readout_ch;
                    wf_sample_idx <= readout_idx;
                    wf_amplitude  <= readout_amp;
                    wf_sample_out <= circ_buf[{readout_ch, (readout_base + readout_idx) & {BUF_AW{1'b1}}}];

                    if (readout_idx == SPIKE_LEN - 1) begin
                        wf_last       <= 1'b1;
                        readout_state <= RD_DONE;
                    end
                    readout_idx <= readout_idx + 1;
                end

                RD_DONE: begin
                    readout_state <= RD_IDLE;
                end

                default: readout_state <= RD_IDLE;
            endcase
        end
    end

endmodule
