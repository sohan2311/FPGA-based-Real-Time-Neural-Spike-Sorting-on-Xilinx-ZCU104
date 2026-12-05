`timescale 1ns / 1ps

module bandpass_fir #(
    parameter DATA_WIDTH  = 16,
    parameter COEFF_WIDTH = 18,
    parameter ACC_WIDTH   = 48,
    parameter NUM_TAPS    = 63,
    parameter NUM_CHANNELS = 4
)(
    input  wire                    clk,
    input  wire                    rst_n,

    input  wire [DATA_WIDTH-1:0]   data_in,
    input  wire [1:0]              channel_in,
    input  wire                    data_valid_in,

    output reg  [DATA_WIDTH-1:0]   data_out,
    output reg  [1:0]              channel_out,
    output reg                     data_valid_out
);

    localparam NUM_UNIQUE = (NUM_TAPS + 1) / 2;

    reg signed [COEFF_WIDTH-1:0] coeff_rom [0:NUM_UNIQUE-1];

    initial begin

        coeff_rom[ 0] =  18'sd0;
        coeff_rom[ 1] = -18'sd12;
        coeff_rom[ 2] = -18'sd38;
        coeff_rom[ 3] = -18'sd65;
        coeff_rom[ 4] = -18'sd52;
        coeff_rom[ 5] =  18'sd45;
        coeff_rom[ 6] =  18'sd215;
        coeff_rom[ 7] =  18'sd370;
        coeff_rom[ 8] =  18'sd320;
        coeff_rom[ 9] = -18'sd10;
        coeff_rom[10] = -18'sd560;
        coeff_rom[11] = -18'sd1050;
        coeff_rom[12] = -18'sd1050;
        coeff_rom[13] = -18'sd350;
        coeff_rom[14] =  18'sd950;
        coeff_rom[15] =  18'sd2400;
        coeff_rom[16] =  18'sd3200;
        coeff_rom[17] =  18'sd2600;
        coeff_rom[18] =  18'sd500;
        coeff_rom[19] = -18'sd2800;
        coeff_rom[20] = -18'sd5800;
        coeff_rom[21] = -18'sd6800;
        coeff_rom[22] = -18'sd4500;
        coeff_rom[23] =  18'sd1200;
        coeff_rom[24] =  18'sd9000;
        coeff_rom[25] =  18'sd15500;
        coeff_rom[26] =  18'sd17800;
        coeff_rom[27] =  18'sd14500;
        coeff_rom[28] =  18'sd6500;
        coeff_rom[29] = -18'sd3500;
        coeff_rom[30] = -18'sd12000;
        coeff_rom[31] =  18'sd50000;
    end

    localparam DELAY_DEPTH = 64;
    localparam MEM_DEPTH   = NUM_CHANNELS * DELAY_DEPTH;
    localparam MEM_ADDR_W  = $clog2(MEM_DEPTH);

    reg signed [DATA_WIDTH-1:0] delay_mem [0:MEM_DEPTH-1];

    reg [5:0] wr_ptr [0:NUM_CHANNELS-1];

    integer di;
    initial begin
        for (di = 0; di < MEM_DEPTH; di = di + 1)
            delay_mem[di] = 0;
        wr_ptr[0] = 0; wr_ptr[1] = 0; wr_ptr[2] = 0; wr_ptr[3] = 0;
    end

    localparam FSM_IDLE    = 3'd0;
    localparam FSM_WRITE   = 3'd1;
    localparam FSM_MAC     = 3'd2;
    localparam FSM_OUTPUT  = 3'd3;

    reg [2:0]  fsm_state;
    reg [5:0]  mac_cnt;
    reg [1:0]  active_ch;
    reg [5:0]  active_wr_ptr;
    reg signed [ACC_WIDTH-1:0] acc;

    wire [5:0] rd_offset_lo = (active_wr_ptr - mac_cnt) & 6'h3F;
    wire [5:0] rd_offset_hi = (active_wr_ptr - (NUM_TAPS - 1 - mac_cnt)) & 6'h3F;
    wire [MEM_ADDR_W-1:0] rd_addr_lo = {active_ch, rd_offset_lo};
    wire [MEM_ADDR_W-1:0] rd_addr_hi = {active_ch, rd_offset_hi};

    reg signed [DATA_WIDTH-1:0] sample_lo, sample_hi;
    reg signed [DATA_WIDTH:0]   sym_sum;
    reg signed [COEFF_WIDTH-1:0] coeff_val;
    reg signed [DATA_WIDTH+COEFF_WIDTH:0] mult_result;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            fsm_state      <= FSM_IDLE;
            mac_cnt        <= 0;
            acc            <= 0;
            active_ch      <= 0;
            active_wr_ptr  <= 0;
            data_out       <= 0;
            channel_out    <= 0;
            data_valid_out <= 1'b0;
            wr_ptr[0] <= 0; wr_ptr[1] <= 0;
            wr_ptr[2] <= 0; wr_ptr[3] <= 0;
        end else begin
            data_valid_out <= 1'b0;

            case (fsm_state)
                FSM_IDLE: begin
                    if (data_valid_in) begin

                        active_ch     <= channel_in;
                        active_wr_ptr <= wr_ptr[channel_in];
                        delay_mem[{channel_in, wr_ptr[channel_in]}] <= $signed(data_in);
                        wr_ptr[channel_in] <= wr_ptr[channel_in] + 1;
                        acc       <= 0;
                        mac_cnt   <= 0;
                        fsm_state <= FSM_MAC;
                    end
                end

                FSM_MAC: begin

                    sample_lo = delay_mem[rd_addr_lo];
                    sample_hi = delay_mem[rd_addr_hi];

                    if (mac_cnt == NUM_UNIQUE - 1) begin
                        sym_sum = {sample_lo[DATA_WIDTH-1], sample_lo};
                    end else begin
                        sym_sum = {sample_lo[DATA_WIDTH-1], sample_lo} +
                                  {sample_hi[DATA_WIDTH-1], sample_hi};
                    end

                    coeff_val = coeff_rom[mac_cnt];

                    mult_result = sym_sum * coeff_val;
                    acc <= acc + {{(ACC_WIDTH-DATA_WIDTH-COEFF_WIDTH-1){mult_result[DATA_WIDTH+COEFF_WIDTH]}}, mult_result};

                    if (mac_cnt == NUM_UNIQUE - 1) begin
                        fsm_state <= FSM_OUTPUT;
                    end else begin
                        mac_cnt <= mac_cnt + 1;
                    end
                end

                FSM_OUTPUT: begin

                    if (acc[ACC_WIDTH-1]) begin

                        if ($signed(acc[ACC_WIDTH-1:16]) < -32'sd32768)
                            data_out <= -16'sd32768;
                        else
                            data_out <= acc[31:16];
                    end else begin
                        if ($signed(acc[ACC_WIDTH-1:16]) > 32'sd32767)
                            data_out <= 16'sd32767;
                        else
                            data_out <= acc[31:16];
                    end
                    channel_out    <= active_ch;
                    data_valid_out <= 1'b1;
                    fsm_state      <= FSM_IDLE;
                end

                default: fsm_state <= FSM_IDLE;
            endcase
        end
    end

endmodule
