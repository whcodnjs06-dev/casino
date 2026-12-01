// LFSR, 이진수→BCD, 비교기·정산
module tb_alu;
    `include "tb_util.vh"
    `include "casino_defs.vh"

    wire [3:0] num;
    wire       valid;
    lfsr4 u_lfsr (.clk(clk), .num(num), .valid(valid));

    reg  [12:0] bin = 0;
    wire [15:0] bcd;
    bin2bcd u_bcd (.bin(bin), .bcd(bcd));

    reg  [12:0] balance = 0;
    reg  [9:0]  bet = 0;
    reg  [1:0]  bet_type = 0;
    reg  [3:0]  bet_num = 0, win_num = 0;
    wire        win, enough;
    wire [12:0] next_balance;
    bet_alu u_alu (.balance(balance), .bet(bet), .bet_type(bet_type), .bet_num(bet_num),
                   .win_num(win_num), .win(win), .enough(enough), .next_balance(next_balance));

    integer i, n, valid_count;
    integer hits [0:9];

    task settle;
        input [12:0] bal;
        input [9:0]  b;
        input [1:0]  t;
        input [3:0]  bn, wn;
        input        exp_win;
        input [12:0] exp_bal;
        begin
            balance = bal; bet = b; bet_type = t; bet_num = bn; win_num = wn; #1;
            `CHECK(win === exp_win, "win flag")
            `CHECK(next_balance === exp_bal, "next balance")
        end
    endtask

    initial begin
        // 주기 15 동안 0~9가 정확히 한 번씩 유효
        for (i = 0; i < 10; i = i + 1) hits[i] = 0;
        valid_count = 0;
        for (i = 0; i < 15; i = i + 1) begin
            @(negedge clk);
            if (valid) begin
                `CHECK(num <= 9, "lfsr range")
                hits[num] = hits[num] + 1;
                valid_count = valid_count + 1;
            end
        end
        `CHECK(valid_count == 10, "10 valid values per period")
        for (i = 0; i < 10; i = i + 1) `CHECK(hits[i] == 1, "uniform digit")

        for (i = 0; i < 8192; i = i + 1) begin
            bin = i; #1;
            n = bcd[15:12] * 1000 + bcd[11:8] * 100 + bcd[7:4] * 10 + bcd[3:0];
            `CHECK(n == i && bcd[3:0] < 10 && bcd[7:4] < 10 && bcd[11:8] < 10, "bin2bcd")
        end

        settle(100, 20, BT_NUM,  7, 7, 1, 280);   // 제안서 예: 20칩 숫자 적중
        settle(100, 20, BT_NUM,  7, 6, 0, 80);
        settle(100, 20, BT_ODD,  0, 3, 1, 140);
        settle(100, 20, BT_ODD,  0, 4, 0, 80);
        settle(100, 20, BT_EVEN, 0, 0, 1, 140);   // 0은 짝수
        settle(100, 20, BT_EVEN, 0, 9, 0, 80);
        settle(499, 499, BT_NUM, 0, 0, 1, 4990);  // 최대 잔액
        settle(100, 100, BT_NUM, 1, 2, 0, 0);

        balance = 100; bet = 100; #1; `CHECK(enough === 1, "bet == balance allowed")
        bet = 101; #1;                `CHECK(enough === 0, "bet > balance refused")
        bet = 999; #1;                `CHECK(enough === 0, "999 refused")
        finish_tb("tb_alu");
    end
endmodule
