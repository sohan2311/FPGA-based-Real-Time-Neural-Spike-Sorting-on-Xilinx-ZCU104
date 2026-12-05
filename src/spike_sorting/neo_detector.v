`timescale 1ns / 1ps

module neo_detector #(
    parameter DATA_WIDTH    = 16,
    parameter NUM_CHANNELS  = 4,
    parameter REFRACTORY    = 30,
    parameter C_PSI_SHIFT   = 3,
    parameter MEAN_SHIFT    = 8
)(
    input  wire                    clk,
    input  wire                    rst_n,

    input  wire [DATA_WIDTH-1:0]   data_in,
    input  wire [1:0]              channel_in,
    input  wire                    data_valid_in,
    input  wire [1:0]              sens_sel,

    output reg                     spike_detected,
    output reg  [DATA_WIDTH-1:0]   spike_amplitude,
    output reg  [1:0]              channel_out,
    output reg                     data_valid_out,

    output reg  [DATA_WIDTH-1:0]   data_pass,

    output wire [31:0]             neo_value_dbg
);

    reg signed [DATA_WIDTH-1:0] x_n   [0:NUM_CHANNELS-1];
    reg signed [DATA_WIDTH-1:0] x_n1  [0:NUM_CHANNELS-1];
    reg signed [DATA_WIDTH-1:0] x_n2  [0:NUM_CHANNELS-1];

    reg signed [31:0] psi_mean [0:NUM_CHANNELS-1];

    reg [5:0] refrac_cnt [0:NUM_CHANNELS-1];

    integer ii;
    initial begin
        for (ii = 0; ii < NUM_CHANNELS; ii = ii + 1) begin
            x_n[ii]       = 0;
            x_n1[ii]      = 0;
            x_n2[ii]      = 0;
            psi_mean[ii]  = 32'sd1000;
            refrac_cnt[ii] = 0;
        end
    end

    reg                    p1_valid;
    reg [1:0]              p1_channel;
    reg signed [DATA_WIDTH-1:0] p1_data;
    reg signed [DATA_WIDTH-1:0] p1_xn, p1_xn1, p1_xn2;

    reg                    p2_valid;
    reg [1:0]              p2_channel;
    reg signed [DATA_WIDTH-1:0] p2_data;
    reg signed [31:0]      p2_psi;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            p1_valid   <= 1'b0;
            p1_channel <= 0;
            p1_data    <= 0;
            p1_xn      <= 0;
            p1_xn1     <= 0;
            p1_xn2     <= 0;
            for (ii = 0; ii < NUM_CHANNELS; ii = ii + 1) begin
                x_n[ii]  <= 0;
                x_n1[ii] <= 0;
                x_n2[ii] <= 0;
            end
        end else begin
            p1_valid <= data_valid_in;
            if (data_valid_in) begin
                p1_channel <= channel_in;
                p1_data    <= $signed(data_in);

                p1_xn  <= x_n[channel_in];
                p1_xn1 <= x_n1[channel_in];
                p1_xn2 <= x_n2[channel_in];

                x_n[channel_in]  <= $signed(data_in);
                x_n1[channel_in] <= x_n[channel_in];
                x_n2[channel_in] <= x_n1[channel_in];
            end
        end
    end

    reg signed [31:0] sq_center;
    reg signed [31:0] cross_prod;
    reg signed [31:0] psi_val;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            p2_valid   <= 1'b0;
            p2_channel <= 0;
            p2_data    <= 0;
            p2_psi     <= 0;
        end else begin
            p2_valid <= p1_valid;
            if (p1_valid) begin
                p2_channel <= p1_channel;
                p2_data    <= p1_data;

                sq_center  = p1_xn * p1_xn;
                cross_prod = p1_xn1 * p1_data;
                psi_val    = sq_center - cross_prod;

                p2_psi <= (psi_val > 0) ? psi_val : 32'sd0;
            end
        end
    end

    assign neo_value_dbg = p2_psi;

    wire signed [31:0] threshold;
    wire signed [31:0] current_mean;
    assign current_mean = psi_mean[p2_channel];
    assign threshold = (sens_sel == 2'd1) ? (current_mean <<< 2) :
                       (sens_sel == 2'd2) ? (current_mean <<< 4) :
                       (sens_sel == 2'd3) ? ((current_mean <<< 4) + (current_mean <<< 3)) :
                                            (current_mean <<< C_PSI_SHIFT);

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            spike_detected <= 1'b0;
            spike_amplitude <= 0;
            channel_out    <= 0;
            data_valid_out <= 1'b0;
            data_pass      <= 0;
            for (ii = 0; ii < NUM_CHANNELS; ii = ii + 1) begin
                psi_mean[ii]   <= 32'sd150000;
                refrac_cnt[ii] <= 0;
            end
        end else begin
            spike_detected <= 1'b0;
            data_valid_out <= 1'b0;

            if (p2_valid) begin
                data_valid_out <= 1'b1;
                channel_out    <= p2_channel;
                data_pass      <= p2_data;

                psi_mean[p2_channel] <= psi_mean[p2_channel] +
                    ((p2_psi - psi_mean[p2_channel]) >>> MEAN_SHIFT);

                if (refrac_cnt[p2_channel] > 0) begin
                    refrac_cnt[p2_channel] <= refrac_cnt[p2_channel] - 1;
                end

                if ((p2_psi > threshold) && (refrac_cnt[p2_channel] == 0) && (threshold > 0)) begin
                    spike_detected  <= 1'b1;

                    spike_amplitude <= (p2_data[DATA_WIDTH-1]) ? (-p2_data) : p2_data;
                    refrac_cnt[p2_channel] <= REFRACTORY;
                end else begin
                    spike_amplitude <= 0;
                end
            end
        end
    end

endmodule
