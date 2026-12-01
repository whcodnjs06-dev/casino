// 게임 상태 → LCD 두 줄(각 16자). 첫 글자가 [127:120]
module lcd_text(
    input  wire [3:0]   state,
    input  wire [1:0]   bet_type,
    input  wire [3:0]   bet_num,
    input  wire [11:0]  amount_bcd,   // 백, 십, 일
    input  wire [3:0]   win_num,
    input  wire         win,
    output wire [127:0] line1,
    output wire [127:0] line2
);
    `include "casino_defs.vh"

    localparam [127:0] BLANK = "                ";

    wire [7:0] h = {4'h3, amount_bcd[11:8]};
    wire [7:0] t = {4'h3, amount_bcd[7:4]};
    wire [7:0] o = {4'h3, amount_bcd[3:0]};

    // 금액은 앞자리 0 없이 왼쪽 정렬
    wire [23:0] amount_text = (amount_bcd[11:8] != 0) ? {h, t, o} :
                              (amount_bcd[7:4]  != 0) ? {t, o, " "} :
                                                        {o, "  "};

    wire [7:0] bet_char = {4'h3, bet_num};
    wire [7:0] win_char = {4'h3, win_num};

    wire [127:0] bet_line = (bet_type == BT_ODD)  ? "BET: ODD        " :
                            (bet_type == BT_EVEN) ? "BET: EVEN       " :
                                                    {"BET: No.", bet_char, "       "};

    wire [127:0] result_line = win ? {"No.", win_char, " WIN!       "}
                                   : {"No.", win_char, " LOSE       "};

    wire spinning = (state == ST_DRAW) || (state == ST_SPIN) ||
                    (state == ST_JUDGE) || (state == ST_SETTLE);
    wire ended    = (state == ST_GAME_OVER) || (state == ST_JACKPOT);

    assign line1 = (state == ST_IDLE)       ? "MINI CASINO     " :
                   (state == ST_BET_SELECT) ? "SELECT YOUR BET " :
                   (state == ST_BET_AMOUNT) ? bet_line :
                   (state == ST_NO_MONEY)   ? "NOT ENOUGH CHIPS" :
                   spinning                 ? "SPINNING...     " :
                   (state == ST_RESULT || state == ST_CHECK) ? result_line :
                   (state == ST_GAME_OVER)  ? "GAME OVER       " :
                   (state == ST_JACKPOT)    ? "JACKPOT!        " :
                                              BLANK;

    assign line2 = (state == ST_BET_SELECT) ? "0-9 *:ODD #:EVEN" :
                   (state == ST_BET_AMOUNT) ? {"AMOUNT: ", amount_text, "     "} :
                   spinning                 ? bet_line :
                   ended                    ? "RESET: DIP1     " :
                                              BLANK;
endmodule
