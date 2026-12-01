// 키패드 d2b: 12개 직결 버튼의 눌림 펄스 → 4비트 키 코드
// rise[0..8] = 1~9, rise[9] = *, rise[10] = 0, rise[11] = #
module keypad_enc(
    input  wire [11:0] rise,
    output wire        valid,
    output reg  [3:0]  code
);
    `include "casino_defs.vh"

    assign valid = |rise;

    always @(*) begin
        if      (rise[0])  code = 4'd1;
        else if (rise[1])  code = 4'd2;
        else if (rise[2])  code = 4'd3;
        else if (rise[3])  code = 4'd4;
        else if (rise[4])  code = 4'd5;
        else if (rise[5])  code = 4'd6;
        else if (rise[6])  code = 4'd7;
        else if (rise[7])  code = 4'd8;
        else if (rise[8])  code = 4'd9;
        else if (rise[9])  code = KEY_STAR;
        else if (rise[10]) code = 4'd0;
        else if (rise[11]) code = KEY_HASH;
        else               code = 4'd0;
    end
endmodule
