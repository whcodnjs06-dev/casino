// 게임 진행 FSM과 레지스터(잔액, 베팅액, 베팅 종류, 당첨 숫자, 연승)
module game_fsm #(
    parameter integer CLK_HZ = 1_000_000
)(
    input  wire        clk,
    input  wire        rst,          // DIP1: 1인 동안 IDLE
    input  wire        start,        // DIP2 상승 펄스
    input  wire        key_valid,
    input  wire [3:0]  key_code,
    input  wire [3:0]  lfsr_num,
    input  wire        lfsr_valid,
    input  wire        spin_done,
    output reg  [3:0]  state    = 4'd0,
    output reg  [12:0] balance  = 13'd0,
    output reg  [1:0]  bet_type = 2'd0,
    output reg  [3:0]  bet_num  = 4'd0,
    output reg  [9:0]  amount   = 10'd0,
    output reg  [3:0]  win_num  = 4'd0,
    output reg         win      = 1'b0,
    output reg  [3:0]  streak   = 4'd0,
    output reg         spin_start  = 1'b0,
    output reg         ev_nomoney  = 1'b0,
    output reg         ev_win      = 1'b0,
    output reg         ev_lose     = 1'b0,
    output reg         ev_gameover = 1'b0,
    output reg         ev_jackpot  = 1'b0
);
    `include "casino_defs.vh"

    localparam [12:0] START_CHIPS   = 13'd100;
    localparam [12:0] JACKPOT_CHIPS = 13'd500;
    localparam integer WARN_CYCLES   = CLK_HZ;       // 경고 약 1초
    localparam integer RESULT_CYCLES = 3 * CLK_HZ;   // 결과 연출 약 3초

    wire        alu_win, enough;
    wire [12:0] next_balance;
    bet_alu u_alu (
        .balance(balance), .bet(amount), .bet_type(bet_type), .bet_num(bet_num),
        .win_num(win_num), .win(alu_win), .enough(enough), .next_balance(next_balance));

    wire is_digit = key_valid && (key_code <= 4'd9);
    wire is_star  = key_valid && (key_code == KEY_STAR);
    wire is_hash  = key_valid && (key_code == KEY_HASH);

    // 금액 x 10 + 숫자 (x10 = x8 + x2)
    wire [13:0] amount_next = ({4'd0, amount} << 3) + ({4'd0, amount} << 1) + {10'd0, key_code};

    reg [31:0] timer = 0;

    always @(posedge clk) begin
        spin_start  <= 1'b0;
        ev_nomoney  <= 1'b0;
        ev_win      <= 1'b0;
        ev_lose     <= 1'b0;
        ev_gameover <= 1'b0;
        ev_jackpot  <= 1'b0;

        if (rst) begin
            state    <= ST_IDLE;
            balance  <= 13'd0;
            bet_type <= BT_NUM;
            bet_num  <= 4'd0;
            amount   <= 10'd0;
            win_num  <= 4'd0;
            win      <= 1'b0;
            streak   <= 4'd0;
            timer    <= 0;
        end else begin
            case (state)
                ST_IDLE:
                    if (start) begin
                        balance <= START_CHIPS;
                        state   <= ST_BET_SELECT;
                    end

                ST_BET_SELECT:
                    if (key_valid) begin
                        if (is_digit)     begin bet_type <= BT_NUM; bet_num <= key_code; end
                        else if (is_star) bet_type <= BT_ODD;
                        else              bet_type <= BT_EVEN;
                        amount <= 10'd0;
                        state  <= ST_BET_AMOUNT;
                    end

                ST_BET_AMOUNT:
                    if (is_digit) begin
                        if (amount_next <= 14'd999) amount <= amount_next[9:0];
                    end else if (is_star) begin
                        amount <= 10'd0;
                    end else if (is_hash && amount != 10'd0) begin
                        if (enough) begin
                            state <= ST_DRAW;
                        end else begin
                            state      <= ST_NO_MONEY;
                            ev_nomoney <= 1'b1;
                            timer      <= 0;
                        end
                    end

                ST_NO_MONEY:
                    if (timer == WARN_CYCLES - 1) begin
                        amount <= 10'd0;
                        state  <= ST_BET_AMOUNT;
                    end else begin
                        timer <= timer + 1'b1;
                    end

                ST_DRAW:
                    if (lfsr_valid) begin
                        win_num    <= lfsr_num;
                        spin_start <= 1'b1;
                        state      <= ST_SPIN;
                    end

                ST_SPIN:
                    if (spin_done) state <= ST_JUDGE;

                ST_JUDGE: begin
                    win   <= alu_win;
                    state <= ST_SETTLE;
                end

                ST_SETTLE: begin
                    balance <= next_balance;
                    if (win) begin
                        ev_win <= 1'b1;
                        if (streak != 4'd8) streak <= streak + 1'b1;
                    end else begin
                        ev_lose <= 1'b1;
                        streak  <= 4'd0;
                    end
                    timer <= 0;
                    state <= ST_RESULT;
                end

                ST_RESULT:
                    if (timer == RESULT_CYCLES - 1) state <= ST_CHECK;
                    else timer <= timer + 1'b1;

                ST_CHECK: begin
                    amount <= 10'd0;
                    if (balance == 13'd0) begin
                        state       <= ST_GAME_OVER;
                        ev_gameover <= 1'b1;
                    end else if (balance >= JACKPOT_CHIPS) begin
                        state      <= ST_JACKPOT;
                        ev_jackpot <= 1'b1;
                    end else begin
                        state <= ST_BET_SELECT;
                    end
                end

                ST_GAME_OVER, ST_JACKPOT: ;   // 리셋만 받는다

                default: state <= ST_IDLE;
            endcase
        end
    end
endmodule
