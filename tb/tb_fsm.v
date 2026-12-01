// 게임 FSM: 입력 펄스를 직접 넣고 상태·레지스터를 확인
module tb_fsm;
    `include "tb_util.vh"
    `include "casino_defs.vh"

    reg        rst = 0, start = 0, key_valid = 0, lfsr_valid = 1, spin_done = 0;
    reg  [3:0] key_code = 0, lfsr_num = 0;
    wire [3:0] state, bet_num, win_num, streak;
    wire [12:0] balance;
    wire [1:0] bet_type;
    wire [9:0] amount;
    wire       win, spin_start;
    wire       ev_nomoney, ev_win, ev_lose, ev_gameover, ev_jackpot;

    game_fsm #(.CLK_HZ(100)) dut (   // 경고 100클럭, 결과 300클럭
        .clk(clk), .rst(rst), .start(start), .key_valid(key_valid), .key_code(key_code),
        .lfsr_num(lfsr_num), .lfsr_valid(lfsr_valid), .spin_done(spin_done),
        .state(state), .balance(balance), .bet_type(bet_type), .bet_num(bet_num),
        .amount(amount), .win_num(win_num), .win(win), .streak(streak), .spin_start(spin_start),
        .ev_nomoney(ev_nomoney), .ev_win(ev_win), .ev_lose(ev_lose),
        .ev_gameover(ev_gameover), .ev_jackpot(ev_jackpot));

    integer n_spin = 0, n_nomoney = 0, n_win = 0, n_lose = 0, n_over = 0, n_jack = 0;
    always @(posedge clk) begin
        if (spin_start)  n_spin    = n_spin + 1;
        if (ev_nomoney)  n_nomoney = n_nomoney + 1;
        if (ev_win)      n_win     = n_win + 1;
        if (ev_lose)     n_lose    = n_lose + 1;
        if (ev_gameover) n_over    = n_over + 1;
        if (ev_jackpot)  n_jack    = n_jack + 1;
    end

    task key;
        input [3:0] c;
        begin
            @(negedge clk); key_code = c; key_valid = 1;
            @(negedge clk); key_valid = 0;
            wait_cycles(2);
        end
    endtask

    task press_start;
        begin
            @(negedge clk); start = 1;
            @(negedge clk); start = 0;
            wait_cycles(2);
        end
    endtask

    task reset_game;
        begin
            rst = 1; wait_cycles(3); rst = 0; wait_cycles(2);
        end
    endtask

    // SPIN 상태에서 회전 완료를 알리고 결과 화면이 끝날 때까지 진행
    task finish_spin;
        begin
            wait_cycles(3);
            `CHECK(state === ST_SPIN, "waiting in SPIN")
            @(negedge clk); spin_done = 1;
            @(negedge clk); spin_done = 0;
            wait_cycles(5);
            `CHECK(state === ST_RESULT, "RESULT after settle")
            key(5); key(KEY_HASH);
            `CHECK(state === ST_RESULT, "keys ignored in RESULT")
            wait_cycles(310);
        end
    endtask

    initial begin
        wait_cycles(3);
        `CHECK(state === ST_IDLE && balance === 0, "power on idle")
        key(3); `CHECK(state === ST_IDLE, "keys ignored in IDLE")
        press_start;
        `CHECK(state === ST_BET_SELECT && balance === 100, "start gives 100")

        key(KEY_STAR); `CHECK(state === ST_BET_AMOUNT && bet_type === BT_ODD, "* = odd")
        reset_game; press_start;
        key(KEY_HASH); `CHECK(state === ST_BET_AMOUNT && bet_type === BT_EVEN, "# = even")
        reset_game; press_start;
        key(7); `CHECK(state === ST_BET_AMOUNT && bet_type === BT_NUM && bet_num === 7, "number bet")

        key(KEY_HASH); `CHECK(state === ST_BET_AMOUNT && n_spin == 0, "zero bet not confirmed")
        key(0); key(KEY_HASH); `CHECK(state === ST_BET_AMOUNT && n_spin == 0, "00 not confirmed")
        key(9); key(9); key(9); `CHECK(amount === 999, "3 digits")
        key(5); `CHECK(amount === 999, "4th digit ignored")
        key(KEY_STAR); `CHECK(amount === 0 && state === ST_BET_AMOUNT, "* clears")
        key(1); key(0); key(1); `CHECK(amount === 101, "101")
        key(KEY_HASH);
        `CHECK(state === ST_NO_MONEY && n_nomoney == 1, "101 > 100 refused")
        key(5); `CHECK(state === ST_NO_MONEY, "keys ignored in NO_MONEY")
        wait_cycles(110);
        `CHECK(state === ST_BET_AMOUNT && amount === 0 && balance === 100, "back to amount")

        // 숫자 적중, LFSR 값이 유효해질 때까지 재추첨
        key(2); key(0);
        lfsr_valid = 0; lfsr_num = 12;
        key(KEY_HASH);
        `CHECK(state === ST_DRAW && n_spin == 0, "wait for valid lfsr")
        @(negedge clk); lfsr_num = 7; lfsr_valid = 1;
        @(negedge clk); lfsr_num = 3;
        wait_cycles(2);
        `CHECK(win_num === 7 && n_spin == 1, "first valid value latched once")
        key(1); `CHECK(state === ST_SPIN, "keys ignored in SPIN")
        finish_spin;
        `CHECK(balance === 280 && win === 1 && n_win == 1 && streak === 1, "number win")
        `CHECK(state === ST_BET_SELECT && amount === 0, "next round")

        // 홀 적중 → 연승 2, 실패 → 0
        lfsr_num = 5; key(KEY_STAR); key(1); key(0); key(KEY_HASH); finish_spin;
        `CHECK(balance === 300 && streak === 2, "odd win")
        lfsr_num = 5; key(KEY_HASH); key(5); key(0); key(KEY_HASH); finish_spin;
        `CHECK(balance === 250 && streak === 0 && n_lose == 1, "even lose")

        // 전액 베팅 후 실패 → GAME OVER
        lfsr_num = 1; key(2); key(2); key(5); key(0); key(KEY_HASH); finish_spin;
        `CHECK(state === ST_GAME_OVER && balance === 0 && n_over == 1, "game over")
        key(1); key(KEY_HASH); press_start;
        `CHECK(state === ST_GAME_OVER, "only reset leaves GAME_OVER")
        reset_game;
        `CHECK(state === ST_IDLE && balance === 0 && amount === 0 && streak === 0, "reset clears")

        // 정확히 500 → JACKPOT
        press_start;
        lfsr_num = 3; key(3); key(2); key(0); key(KEY_HASH); finish_spin;   // 100 + 180 = 280
        lfsr_num = 3; key(KEY_STAR); key(1); key(1); key(0); key(KEY_HASH); finish_spin; // 500
        `CHECK(state === ST_JACKPOT && balance === 500 && n_jack == 1, "jackpot at 500")
        key(1); press_start; `CHECK(state === ST_JACKPOT, "only reset leaves JACKPOT")

        // 스핀 중 리셋, 리셋을 올린 동안은 시작 무시
        reset_game; press_start; key(1); key(1); key(KEY_HASH); wait_cycles(3);
        `CHECK(state === ST_SPIN, "spinning")
        rst = 1; wait_cycles(3); press_start;
        `CHECK(state === ST_IDLE && balance === 0, "reset held")
        rst = 0; wait_cycles(3);
        `CHECK(state === ST_IDLE, "idle after reset")
        finish_tb("tb_fsm");
    end
endmodule
