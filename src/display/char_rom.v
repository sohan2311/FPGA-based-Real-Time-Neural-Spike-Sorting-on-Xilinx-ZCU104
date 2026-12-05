`timescale 1ns / 1ps

module char_rom (
    input  wire [6:0] char_code,
    input  wire [3:0] glyph_y,
    output reg  [7:0] glyph_row
);

    always @(*) begin
        case (char_code)

            7'd48:
                case (glyph_y)
                    4'd2:  glyph_row = 8'b00111100;
                    4'd3:  glyph_row = 8'b01100110;
                    4'd4:  glyph_row = 8'b01101110;
                    4'd5:  glyph_row = 8'b01110110;
                    4'd6:  glyph_row = 8'b01100110;
                    4'd7:  glyph_row = 8'b01100110;
                    4'd8:  glyph_row = 8'b01100110;
                    4'd9:  glyph_row = 8'b01100110;
                    4'd10: glyph_row = 8'b01100110;
                    4'd11: glyph_row = 8'b00111100;
                    default: glyph_row = 8'b00000000;
                endcase
            7'd49:
                case (glyph_y)
                    4'd2:  glyph_row = 8'b00011000;
                    4'd3:  glyph_row = 8'b00111000;
                    4'd4:  glyph_row = 8'b01011000;
                    4'd5:  glyph_row = 8'b00011000;
                    4'd6:  glyph_row = 8'b00011000;
                    4'd7:  glyph_row = 8'b00011000;
                    4'd8:  glyph_row = 8'b00011000;
                    4'd9:  glyph_row = 8'b00011000;
                    4'd10: glyph_row = 8'b00011000;
                    4'd11: glyph_row = 8'b01111110;
                    default: glyph_row = 8'b00000000;
                endcase
            7'd50:
                case (glyph_y)
                    4'd2:  glyph_row = 8'b00111100;
                    4'd3:  glyph_row = 8'b01100110;
                    4'd4:  glyph_row = 8'b00000110;
                    4'd5:  glyph_row = 8'b00001100;
                    4'd6:  glyph_row = 8'b00011000;
                    4'd7:  glyph_row = 8'b00110000;
                    4'd8:  glyph_row = 8'b01100000;
                    4'd9:  glyph_row = 8'b01100000;
                    4'd10: glyph_row = 8'b01100010;
                    4'd11: glyph_row = 8'b01111110;
                    default: glyph_row = 8'b00000000;
                endcase
            7'd51:
                case (glyph_y)
                    4'd2:  glyph_row = 8'b00111100;
                    4'd3:  glyph_row = 8'b01100110;
                    4'd4:  glyph_row = 8'b00000110;
                    4'd5:  glyph_row = 8'b00000110;
                    4'd6:  glyph_row = 8'b00011100;
                    4'd7:  glyph_row = 8'b00000110;
                    4'd8:  glyph_row = 8'b00000110;
                    4'd9:  glyph_row = 8'b00000110;
                    4'd10: glyph_row = 8'b01100110;
                    4'd11: glyph_row = 8'b00111100;
                    default: glyph_row = 8'b00000000;
                endcase
            7'd52:
                case (glyph_y)
                    4'd2:  glyph_row = 8'b00001100;
                    4'd3:  glyph_row = 8'b00011100;
                    4'd4:  glyph_row = 8'b00101100;
                    4'd5:  glyph_row = 8'b01001100;
                    4'd6:  glyph_row = 8'b01101100;
                    4'd7:  glyph_row = 8'b01111110;
                    4'd8:  glyph_row = 8'b00001100;
                    4'd9:  glyph_row = 8'b00001100;
                    4'd10: glyph_row = 8'b00001100;
                    4'd11: glyph_row = 8'b00001100;
                    default: glyph_row = 8'b00000000;
                endcase
            7'd53:
                case (glyph_y)
                    4'd2:  glyph_row = 8'b01111110;
                    4'd3:  glyph_row = 8'b01100000;
                    4'd4:  glyph_row = 8'b01100000;
                    4'd5:  glyph_row = 8'b01111100;
                    4'd6:  glyph_row = 8'b00000110;
                    4'd7:  glyph_row = 8'b00000110;
                    4'd8:  glyph_row = 8'b00000110;
                    4'd9:  glyph_row = 8'b00000110;
                    4'd10: glyph_row = 8'b01100110;
                    4'd11: glyph_row = 8'b00111100;
                    default: glyph_row = 8'b00000000;
                endcase
            7'd54:
                case (glyph_y)
                    4'd2:  glyph_row = 8'b00111100;
                    4'd3:  glyph_row = 8'b01100110;
                    4'd4:  glyph_row = 8'b01100000;
                    4'd5:  glyph_row = 8'b01111100;
                    4'd6:  glyph_row = 8'b01100110;
                    4'd7:  glyph_row = 8'b01100110;
                    4'd8:  glyph_row = 8'b01100110;
                    4'd9:  glyph_row = 8'b01100110;
                    4'd10: glyph_row = 8'b01100110;
                    4'd11: glyph_row = 8'b00111100;
                    default: glyph_row = 8'b00000000;
                endcase
            7'd55:
                case (glyph_y)
                    4'd2:  glyph_row = 8'b01111110;
                    4'd3:  glyph_row = 8'b01100110;
                    4'd4:  glyph_row = 8'b00000110;
                    4'd5:  glyph_row = 8'b00001100;
                    4'd6:  glyph_row = 8'b00001100;
                    4'd7:  glyph_row = 8'b00011000;
                    4'd8:  glyph_row = 8'b00011000;
                    4'd9:  glyph_row = 8'b00110000;
                    4'd10: glyph_row = 8'b00110000;
                    4'd11: glyph_row = 8'b00110000;
                    default: glyph_row = 8'b00000000;
                endcase
            7'd56:
                case (glyph_y)
                    4'd2:  glyph_row = 8'b00111100;
                    4'd3:  glyph_row = 8'b01100110;
                    4'd4:  glyph_row = 8'b01100110;
                    4'd5:  glyph_row = 8'b01100110;
                    4'd6:  glyph_row = 8'b00111100;
                    4'd7:  glyph_row = 8'b01100110;
                    4'd8:  glyph_row = 8'b01100110;
                    4'd9:  glyph_row = 8'b01100110;
                    4'd10: glyph_row = 8'b01100110;
                    4'd11: glyph_row = 8'b00111100;
                    default: glyph_row = 8'b00000000;
                endcase
            7'd57:
                case (glyph_y)
                    4'd2:  glyph_row = 8'b00111100;
                    4'd3:  glyph_row = 8'b01100110;
                    4'd4:  glyph_row = 8'b01100110;
                    4'd5:  glyph_row = 8'b01100110;
                    4'd6:  glyph_row = 8'b00111110;
                    4'd7:  glyph_row = 8'b00000110;
                    4'd8:  glyph_row = 8'b00000110;
                    4'd9:  glyph_row = 8'b00000110;
                    4'd10: glyph_row = 8'b01100110;
                    4'd11: glyph_row = 8'b00111100;
                    default: glyph_row = 8'b00000000;
                endcase

            7'd65:
                case (glyph_y)
                    4'd2:  glyph_row = 8'b00011000;
                    4'd3:  glyph_row = 8'b00111100;
                    4'd4:  glyph_row = 8'b01100110;
                    4'd5:  glyph_row = 8'b01100110;
                    4'd6:  glyph_row = 8'b01111110;
                    4'd7:  glyph_row = 8'b01100110;
                    4'd8:  glyph_row = 8'b01100110;
                    4'd9:  glyph_row = 8'b01100110;
                    4'd10: glyph_row = 8'b01100110;
                    4'd11: glyph_row = 8'b01100110;
                    default: glyph_row = 8'b00000000;
                endcase
            7'd66:
                case (glyph_y)
                    4'd2:  glyph_row = 8'b01111100;
                    4'd3:  glyph_row = 8'b01100110;
                    4'd4:  glyph_row = 8'b01100110;
                    4'd5:  glyph_row = 8'b01111100;
                    4'd6:  glyph_row = 8'b01100110;
                    4'd7:  glyph_row = 8'b01100110;
                    4'd8:  glyph_row = 8'b01100110;
                    4'd9:  glyph_row = 8'b01100110;
                    4'd10: glyph_row = 8'b01100110;
                    4'd11: glyph_row = 8'b01111100;
                    default: glyph_row = 8'b00000000;
                endcase
            7'd67:
                case (glyph_y)
                    4'd2:  glyph_row = 8'b00111100;
                    4'd3:  glyph_row = 8'b01100110;
                    4'd4:  glyph_row = 8'b01100000;
                    4'd5:  glyph_row = 8'b01100000;
                    4'd6:  glyph_row = 8'b01100000;
                    4'd7:  glyph_row = 8'b01100000;
                    4'd8:  glyph_row = 8'b01100000;
                    4'd9:  glyph_row = 8'b01100000;
                    4'd10: glyph_row = 8'b01100110;
                    4'd11: glyph_row = 8'b00111100;
                    default: glyph_row = 8'b00000000;
                endcase
            7'd68:
                case (glyph_y)
                    4'd2:  glyph_row = 8'b01111000;
                    4'd3:  glyph_row = 8'b01101100;
                    4'd4:  glyph_row = 8'b01100110;
                    4'd5:  glyph_row = 8'b01100110;
                    4'd6:  glyph_row = 8'b01100110;
                    4'd7:  glyph_row = 8'b01100110;
                    4'd8:  glyph_row = 8'b01100110;
                    4'd9:  glyph_row = 8'b01100110;
                    4'd10: glyph_row = 8'b01101100;
                    4'd11: glyph_row = 8'b01111000;
                    default: glyph_row = 8'b00000000;
                endcase
            7'd69:
                case (glyph_y)
                    4'd2:  glyph_row = 8'b01111110;
                    4'd3:  glyph_row = 8'b01100000;
                    4'd4:  glyph_row = 8'b01100000;
                    4'd5:  glyph_row = 8'b01100000;
                    4'd6:  glyph_row = 8'b01111100;
                    4'd7:  glyph_row = 8'b01100000;
                    4'd8:  glyph_row = 8'b01100000;
                    4'd9:  glyph_row = 8'b01100000;
                    4'd10: glyph_row = 8'b01100000;
                    4'd11: glyph_row = 8'b01111110;
                    default: glyph_row = 8'b00000000;
                endcase
            7'd70:
                case (glyph_y)
                    4'd2:  glyph_row = 8'b01111110;
                    4'd3:  glyph_row = 8'b01100000;
                    4'd4:  glyph_row = 8'b01100000;
                    4'd5:  glyph_row = 8'b01100000;
                    4'd6:  glyph_row = 8'b01111100;
                    4'd7:  glyph_row = 8'b01100000;
                    4'd8:  glyph_row = 8'b01100000;
                    4'd9:  glyph_row = 8'b01100000;
                    4'd10: glyph_row = 8'b01100000;
                    4'd11: glyph_row = 8'b01100000;
                    default: glyph_row = 8'b00000000;
                endcase
            7'd71:
                case (glyph_y)
                    4'd2:  glyph_row = 8'b00111100;
                    4'd3:  glyph_row = 8'b01100110;
                    4'd4:  glyph_row = 8'b01100000;
                    4'd5:  glyph_row = 8'b01100000;
                    4'd6:  glyph_row = 8'b01101110;
                    4'd7:  glyph_row = 8'b01100110;
                    4'd8:  glyph_row = 8'b01100110;
                    4'd9:  glyph_row = 8'b01100110;
                    4'd10: glyph_row = 8'b01100110;
                    4'd11: glyph_row = 8'b00111100;
                    default: glyph_row = 8'b00000000;
                endcase
            7'd72:
                case (glyph_y)
                    4'd2:  glyph_row = 8'b01100110;
                    4'd3:  glyph_row = 8'b01100110;
                    4'd4:  glyph_row = 8'b01100110;
                    4'd5:  glyph_row = 8'b01100110;
                    4'd6:  glyph_row = 8'b01111110;
                    4'd7:  glyph_row = 8'b01100110;
                    4'd8:  glyph_row = 8'b01100110;
                    4'd9:  glyph_row = 8'b01100110;
                    4'd10: glyph_row = 8'b01100110;
                    4'd11: glyph_row = 8'b01100110;
                    default: glyph_row = 8'b00000000;
                endcase
            7'd73:
                case (glyph_y)
                    4'd2:  glyph_row = 8'b00111100;
                    4'd3:  glyph_row = 8'b00011000;
                    4'd4:  glyph_row = 8'b00011000;
                    4'd5:  glyph_row = 8'b00011000;
                    4'd6:  glyph_row = 8'b00011000;
                    4'd7:  glyph_row = 8'b00011000;
                    4'd8:  glyph_row = 8'b00011000;
                    4'd9:  glyph_row = 8'b00011000;
                    4'd10: glyph_row = 8'b00011000;
                    4'd11: glyph_row = 8'b00111100;
                    default: glyph_row = 8'b00000000;
                endcase
            7'd75:
                case (glyph_y)
                    4'd2:  glyph_row = 8'b01100110;
                    4'd3:  glyph_row = 8'b01101100;
                    4'd4:  glyph_row = 8'b01111000;
                    4'd5:  glyph_row = 8'b01110000;
                    4'd6:  glyph_row = 8'b01111000;
                    4'd7:  glyph_row = 8'b01101100;
                    4'd8:  glyph_row = 8'b01100110;
                    4'd9:  glyph_row = 8'b01100110;
                    4'd10: glyph_row = 8'b01100110;
                    4'd11: glyph_row = 8'b01100110;
                    default: glyph_row = 8'b00000000;
                endcase
            7'd76:
                case (glyph_y)
                    4'd2:  glyph_row = 8'b01100000;
                    4'd3:  glyph_row = 8'b01100000;
                    4'd4:  glyph_row = 8'b01100000;
                    4'd5:  glyph_row = 8'b01100000;
                    4'd6:  glyph_row = 8'b01100000;
                    4'd7:  glyph_row = 8'b01100000;
                    4'd8:  glyph_row = 8'b01100000;
                    4'd9:  glyph_row = 8'b01100000;
                    4'd10: glyph_row = 8'b01100000;
                    4'd11: glyph_row = 8'b01111110;
                    default: glyph_row = 8'b00000000;
                endcase
            7'd77:
                case (glyph_y)
                    4'd2:  glyph_row = 8'b01100011;
                    4'd3:  glyph_row = 8'b01110111;
                    4'd4:  glyph_row = 8'b01111111;
                    4'd5:  glyph_row = 8'b01101011;
                    4'd6:  glyph_row = 8'b01100011;
                    4'd7:  glyph_row = 8'b01100011;
                    4'd8:  glyph_row = 8'b01100011;
                    4'd9:  glyph_row = 8'b01100011;
                    4'd10: glyph_row = 8'b01100011;
                    4'd11: glyph_row = 8'b01100011;
                    default: glyph_row = 8'b00000000;
                endcase
            7'd78:
                case (glyph_y)
                    4'd2:  glyph_row = 8'b01100011;
                    4'd3:  glyph_row = 8'b01110011;
                    4'd4:  glyph_row = 8'b01111011;
                    4'd5:  glyph_row = 8'b01101111;
                    4'd6:  glyph_row = 8'b01100111;
                    4'd7:  glyph_row = 8'b01100011;
                    4'd8:  glyph_row = 8'b01100011;
                    4'd9:  glyph_row = 8'b01100011;
                    4'd10: glyph_row = 8'b01100011;
                    4'd11: glyph_row = 8'b01100011;
                    default: glyph_row = 8'b00000000;
                endcase
            7'd79:
                case (glyph_y)
                    4'd2:  glyph_row = 8'b00111100;
                    4'd3:  glyph_row = 8'b01100110;
                    4'd4:  glyph_row = 8'b01100110;
                    4'd5:  glyph_row = 8'b01100110;
                    4'd6:  glyph_row = 8'b01100110;
                    4'd7:  glyph_row = 8'b01100110;
                    4'd8:  glyph_row = 8'b01100110;
                    4'd9:  glyph_row = 8'b01100110;
                    4'd10: glyph_row = 8'b01100110;
                    4'd11: glyph_row = 8'b00111100;
                    default: glyph_row = 8'b00000000;
                endcase
            7'd80:
                case (glyph_y)
                    4'd2:  glyph_row = 8'b01111100;
                    4'd3:  glyph_row = 8'b01100110;
                    4'd4:  glyph_row = 8'b01100110;
                    4'd5:  glyph_row = 8'b01100110;
                    4'd6:  glyph_row = 8'b01111100;
                    4'd7:  glyph_row = 8'b01100000;
                    4'd8:  glyph_row = 8'b01100000;
                    4'd9:  glyph_row = 8'b01100000;
                    4'd10: glyph_row = 8'b01100000;
                    4'd11: glyph_row = 8'b01100000;
                    default: glyph_row = 8'b00000000;
                endcase
            7'd82:
                case (glyph_y)
                    4'd2:  glyph_row = 8'b01111100;
                    4'd3:  glyph_row = 8'b01100110;
                    4'd4:  glyph_row = 8'b01100110;
                    4'd5:  glyph_row = 8'b01111100;
                    4'd6:  glyph_row = 8'b01111000;
                    4'd7:  glyph_row = 8'b01101100;
                    4'd8:  glyph_row = 8'b01100110;
                    4'd9:  glyph_row = 8'b01100110;
                    4'd10: glyph_row = 8'b01100110;
                    4'd11: glyph_row = 8'b01100110;
                    default: glyph_row = 8'b00000000;
                endcase
            7'd83:
                case (glyph_y)
                    4'd2:  glyph_row = 8'b00111100;
                    4'd3:  glyph_row = 8'b01100110;
                    4'd4:  glyph_row = 8'b01100000;
                    4'd5:  glyph_row = 8'b00111100;
                    4'd6:  glyph_row = 8'b00000110;
                    4'd7:  glyph_row = 8'b00000110;
                    4'd8:  glyph_row = 8'b00000110;
                    4'd9:  glyph_row = 8'b00000110;
                    4'd10: glyph_row = 8'b01100110;
                    4'd11: glyph_row = 8'b00111100;
                    default: glyph_row = 8'b00000000;
                endcase
            7'd84:
                case (glyph_y)
                    4'd2:  glyph_row = 8'b01111110;
                    4'd3:  glyph_row = 8'b00011000;
                    4'd4:  glyph_row = 8'b00011000;
                    4'd5:  glyph_row = 8'b00011000;
                    4'd6:  glyph_row = 8'b00011000;
                    4'd7:  glyph_row = 8'b00011000;
                    4'd8:  glyph_row = 8'b00011000;
                    4'd9:  glyph_row = 8'b00011000;
                    4'd10: glyph_row = 8'b00011000;
                    4'd11: glyph_row = 8'b00011000;
                    default: glyph_row = 8'b00000000;
                endcase
            7'd85:
                case (glyph_y)
                    4'd2:  glyph_row = 8'b01100110;
                    4'd3:  glyph_row = 8'b01100110;
                    4'd4:  glyph_row = 8'b01100110;
                    4'd5:  glyph_row = 8'b01100110;
                    4'd6:  glyph_row = 8'b01100110;
                    4'd7:  glyph_row = 8'b01100110;
                    4'd8:  glyph_row = 8'b01100110;
                    4'd9:  glyph_row = 8'b01100110;
                    4'd10: glyph_row = 8'b01100110;
                    4'd11: glyph_row = 8'b00111100;
                    default: glyph_row = 8'b00000000;
                endcase
            7'd86:
                case (glyph_y)
                    4'd2:  glyph_row = 8'b01100110;
                    4'd3:  glyph_row = 8'b01100110;
                    4'd4:  glyph_row = 8'b01100110;
                    4'd5:  glyph_row = 8'b01100110;
                    4'd6:  glyph_row = 8'b01100110;
                    4'd7:  glyph_row = 8'b00111100;
                    4'd8:  glyph_row = 8'b00111100;
                    4'd9:  glyph_row = 8'b00011000;
                    4'd10: glyph_row = 8'b00011000;
                    4'd11: glyph_row = 8'b00011000;
                    default: glyph_row = 8'b00000000;
                endcase
            7'd87:
                case (glyph_y)
                    4'd2:  glyph_row = 8'b01100011;
                    4'd3:  glyph_row = 8'b01100011;
                    4'd4:  glyph_row = 8'b01100011;
                    4'd5:  glyph_row = 8'b01100011;
                    4'd6:  glyph_row = 8'b01101011;
                    4'd7:  glyph_row = 8'b01111111;
                    4'd8:  glyph_row = 8'b01110111;
                    4'd9:  glyph_row = 8'b01100011;
                    4'd10: glyph_row = 8'b01100011;
                    4'd11: glyph_row = 8'b01100011;
                    default: glyph_row = 8'b00000000;
                endcase
            7'd88:
                case (glyph_y)
                    4'd2:  glyph_row = 8'b01100110;
                    4'd3:  glyph_row = 8'b01100110;
                    4'd4:  glyph_row = 8'b00111100;
                    4'd5:  glyph_row = 8'b00011000;
                    4'd6:  glyph_row = 8'b00011000;
                    4'd7:  glyph_row = 8'b00111100;
                    4'd8:  glyph_row = 8'b01100110;
                    4'd9:  glyph_row = 8'b01100110;
                    4'd10: glyph_row = 8'b01100110;
                    4'd11: glyph_row = 8'b01100110;
                    default: glyph_row = 8'b00000000;
                endcase
            7'd89:
                case (glyph_y)
                    4'd2:  glyph_row = 8'b01100110;
                    4'd3:  glyph_row = 8'b01100110;
                    4'd4:  glyph_row = 8'b00111100;
                    4'd5:  glyph_row = 8'b00011000;
                    4'd6:  glyph_row = 8'b00011000;
                    4'd7:  glyph_row = 8'b00011000;
                    4'd8:  glyph_row = 8'b00011000;
                    4'd9:  glyph_row = 8'b00011000;
                    4'd10: glyph_row = 8'b00011000;
                    4'd11: glyph_row = 8'b00011000;
                    default: glyph_row = 8'b00000000;
                endcase
            7'd90:
                case (glyph_y)
                    4'd2:  glyph_row = 8'b01111110;
                    4'd3:  glyph_row = 8'b00000110;
                    4'd4:  glyph_row = 8'b00001100;
                    4'd5:  glyph_row = 8'b00011000;
                    4'd6:  glyph_row = 8'b00110000;
                    4'd7:  glyph_row = 8'b01100000;
                    4'd8:  glyph_row = 8'b01100000;
                    4'd9:  glyph_row = 8'b01100000;
                    4'd10: glyph_row = 8'b01100010;
                    4'd11: glyph_row = 8'b01111110;
                    default: glyph_row = 8'b00000000;
                endcase

            7'd32: glyph_row = 8'b00000000;
            7'd58:
                case (glyph_y)
                    4'd5:  glyph_row = 8'b00011000;
                    4'd6:  glyph_row = 8'b00011000;
                    4'd8:  glyph_row = 8'b00011000;
                    4'd9:  glyph_row = 8'b00011000;
                    default: glyph_row = 8'b00000000;
                endcase
            7'd46:
                case (glyph_y)
                    4'd10: glyph_row = 8'b00011000;
                    4'd11: glyph_row = 8'b00011000;
                    default: glyph_row = 8'b00000000;
                endcase
            7'd45:
                case (glyph_y)
                    4'd6:  glyph_row = 8'b01111110;
                    4'd7:  glyph_row = 8'b01111110;
                    default: glyph_row = 8'b00000000;
                endcase
            7'd47:
                case (glyph_y)
                    4'd2:  glyph_row = 8'b00000011;
                    4'd3:  glyph_row = 8'b00000110;
                    4'd4:  glyph_row = 8'b00001100;
                    4'd5:  glyph_row = 8'b00011000;
                    4'd6:  glyph_row = 8'b00110000;
                    4'd7:  glyph_row = 8'b01100000;
                    4'd8:  glyph_row = 8'b11000000;
                    default: glyph_row = 8'b00000000;
                endcase
            7'd124:
                case (glyph_y)
                    4'd1, 4'd2, 4'd3, 4'd4, 4'd5, 4'd6, 4'd7, 4'd8, 4'd9, 4'd10, 4'd11, 4'd12:
                        glyph_row = 8'b00011000;
                    default: glyph_row = 8'b00000000;
                endcase
            7'd37:
                case (glyph_y)
                    4'd2:  glyph_row = 8'b01100011;
                    4'd3:  glyph_row = 8'b01100110;
                    4'd4:  glyph_row = 8'b00001100;
                    4'd5:  glyph_row = 8'b00011000;
                    4'd6:  glyph_row = 8'b00110000;
                    4'd7:  glyph_row = 8'b01100110;
                    4'd8:  glyph_row = 8'b11000110;
                    default: glyph_row = 8'b00000000;
                endcase
            default: glyph_row = 8'b00000000;
        endcase
    end

endmodule
