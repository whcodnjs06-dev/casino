// 비교기(당첨·잔액 판정)와 가산기/감산기(정산)
module bet_alu(
    input  wire [12:0] balance,
    input  wire [9:0]  bet,
    input  wire [1:0]  bet_type,
    input  wire [3:0]  bet_num,
    input  wire [3:0]  win_num,
    output reg         win,
    output wire        enough,         // 베팅액 <= 잔액
    output wire [12:0] next_balance
);
    `include "casino_defs.vh"

    wire [12:0] b  = {3'b000, bet};
    wire [12:0] x9 = (b << 3) + b;     // 숫자 적중 순이익
    wire [12:0] x2 = b << 1;           // 홀/짝 적중 순이익

    always @(*) begin
        case (bet_type)
            BT_NUM:  win = (win_num == bet_num);
            BT_ODD:  win =  win_num[0];
            BT_EVEN: win = ~win_num[0];   // 0은 짝수
            default: win = 1'b0;
        endcase
    end

    assign enough       = (b <= balance);
    assign next_balance = win ? balance + ((bet_type == BT_NUM) ? x9 : x2)
                              : balance - b;
endmodule
