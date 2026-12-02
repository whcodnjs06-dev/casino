// 미니 카지노 최상위 (HBE-Combo II-DLD, xc7s75fgga484-1)
module top #(
    parameter integer CLK_HZ          = 1_000_000,   // 보드 클럭 스위치와 맞출 것
    parameter integer STEPS_PER_REV   = 200,         // 스텝모터 한 바퀴 풀스텝 수 (모터 사양)
    parameter integer HALF_STEP       = 0,           // 1이면 반스텝(1-2상): 칸 정지 분해능 2배
    parameter integer SEG_ACTIVE_HIGH = 1
)(
    input  wire        clk,
    input  wire        dip_rst,      // DIP1
    input  wire        dip_start,    // DIP2
    input  wire        dip_setup,    // DIP3: 룰렛 영점 맞추기 모드
    input  wire [11:0] key,          // KEY01~KEY12
    output wire [7:0]  seg_data,
    output wire [7:0]  seg_com,
    output wire        lcd_e,
    output wire        lcd_rs,
    output wire        lcd_rw,
    output wire [7:0]  lcd_data,
    output wire [3:0]  stepmotor,    // A, B, /A, /B
    output wire        servo,
    output wire        piezo,
    output wire [3:0]  fled_r,
    output wire [3:0]  fled_g,
    output wire [3:0]  fled_b,
    output wire [7:0]  led
);
    // ---------- 입력부 ----------
    wire dip_rst_level, start_pulse, setup;
    debounce #(.CLK_HZ(CLK_HZ)) u_db_rst   (.clk(clk), .din(dip_rst),   .level(dip_rst_level), .rise());
    debounce #(.CLK_HZ(CLK_HZ)) u_db_setup (.clk(clk), .din(dip_setup), .level(setup), .rise());
    debounce #(.CLK_HZ(CLK_HZ)) u_db_start (.clk(clk), .din(dip_start), .level(),         .rise(start_pulse));

    wire [11:0] key_rise;
    genvar i;
    generate
        for (i = 0; i < 12; i = i + 1) begin : g_key
            debounce #(.CLK_HZ(CLK_HZ)) u_db (.clk(clk), .din(key[i]), .level(), .rise(key_rise[i]));
        end
    endgenerate

    wire       key_valid;
    wire [3:0] key_code;
    keypad_enc u_enc (.rise(key_rise), .valid(key_valid), .code(key_code));

    // ---------- 룰렛 영점 모드 (DIP3 올림) ----------
    // 게임은 리셋 상태로 멈추고 키패드가 모터 조작으로 바뀐다.
    //   1 = 1스텝, 2 = 1칸(1/10바퀴), # = 정확히 1바퀴 (시험용)
    //   DIP3을 내리는 순간 바늘이 가리키는 위치가 0번 칸이 된다.
    localparam integer REV_STEPS = (HALF_STEP != 0) ? STEPS_PER_REV * 2 : STEPS_PER_REV;
    reg setup_d = 1'b0;
    always @(posedge clk) setup_d <= setup;
    wire        set_zero = setup_d & ~setup;
    wire        jog      = setup & (key_rise[0] | key_rise[1] | key_rise[11]);
    wire [15:0] jog_n    = key_rise[11] ? REV_STEPS[15:0] :
                           key_rise[1]  ? (REV_STEPS / 10) :
                                          16'd1;
    wire game_rst = dip_rst_level | setup;

    // ---------- 제어·연산부 ----------
    wire [3:0] lfsr_num;
    wire       lfsr_valid;
    lfsr4 u_lfsr (.clk(clk), .num(lfsr_num), .valid(lfsr_valid));

    wire [3:0]  state, bet_num, win_num, streak;
    wire [12:0] balance;
    wire [1:0]  bet_type;
    wire [9:0]  amount;
    wire        win, spin_start, spin_done, click;
    wire        ev_nomoney, ev_win, ev_lose, ev_gameover, ev_jackpot;

    game_fsm #(.CLK_HZ(CLK_HZ)) u_fsm (
        .clk(clk), .rst(game_rst), .start(start_pulse),
        .key_valid(key_valid), .key_code(key_code),
        .lfsr_num(lfsr_num), .lfsr_valid(lfsr_valid), .spin_done(spin_done),
        .state(state), .balance(balance), .bet_type(bet_type), .bet_num(bet_num),
        .amount(amount), .win_num(win_num), .win(win), .streak(streak),
        .spin_start(spin_start), .ev_nomoney(ev_nomoney), .ev_win(ev_win),
        .ev_lose(ev_lose), .ev_gameover(ev_gameover), .ev_jackpot(ev_jackpot));

    // ---------- 출력부 ----------
    wire [15:0] balance_bcd, amount_bcd;
    bin2bcd u_bcd_balance (.bin(balance),          .bcd(balance_bcd));
    bin2bcd u_bcd_amount  (.bin({3'b000, amount}), .bcd(amount_bcd));

    seg7_display #(.CLK_HZ(CLK_HZ), .SEG_ACTIVE_HIGH(SEG_ACTIVE_HIGH)) u_seg (
        .clk(clk), .bcd(balance_bcd), .seg_data(seg_data), .seg_com(seg_com));

    wire [127:0] line1, line2;
    lcd_text u_text (
        .state(state), .bet_type(bet_type), .bet_num(bet_num), .amount_bcd(amount_bcd[11:0]),
        .win_num(win_num), .win(win), .line1(line1), .line2(line2));

    lcd_ctrl #(.CLK_HZ(CLK_HZ)) u_lcd (
        .clk(clk), .line1(line1), .line2(line2),
        .lcd_e(lcd_e), .lcd_rs(lcd_rs), .lcd_rw(lcd_rw), .lcd_data(lcd_data));

    stepper #(.CLK_HZ(CLK_HZ), .STEPS_PER_REV(STEPS_PER_REV), .HALF_STEP(HALF_STEP)) u_step (
        .clk(clk), .rst(dip_rst_level), .start(spin_start), .target(win_num),
        .jog(jog), .jog_n(jog_n), .zero(set_zero),
        .stepmotor(stepmotor), .busy(), .done(spin_done), .click(click));

    piezo_sfx #(.CLK_HZ(CLK_HZ)) u_piezo (
        .clk(clk), .rst(game_rst), .ev_nomoney(ev_nomoney), .ev_win(ev_win),
        .ev_lose(ev_lose), .ev_gameover(ev_gameover), .ev_jackpot(ev_jackpot),
        .click(click), .piezo(piezo));

    rgb_led #(.CLK_HZ(CLK_HZ)) u_rgb (
        .clk(clk), .state(state), .win(win),
        .fled_r(fled_r), .fled_g(fled_g), .fled_b(fled_b));

    servo_flag #(.CLK_HZ(CLK_HZ)) u_servo (.clk(clk), .state(state), .win(win), .servo(servo));

    streak_led #(.CLK_HZ(CLK_HZ)) u_led (.clk(clk), .state(state), .streak(streak), .led(led));
endmodule
