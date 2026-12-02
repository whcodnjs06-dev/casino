// 전체 통합: 보드 핀 수준에서 스위치·키패드를 조작하고 모터·LCD·7-segment를 관찰
module tb_top;
    `include "tb_util.vh"
    `include "casino_defs.vh"

    localparam MOTOR_STEPS = 200;
    reg dip_rst = 0, dip_start = 0;
    reg [11:0] keypad = 0;
    wire [7:0] seg_data, seg_com, lcd_data, led;
    wire lcd_e, lcd_rs, lcd_rw, servo, piezo;
    wire [3:0] motor, fled_r, fled_g, fled_b;

    top #(.CLK_HZ(20_000), .STEPS_PER_REV(MOTOR_STEPS)) dut (
        .clk(clk), .dip_rst(dip_rst), .dip_start(dip_start), .dip_setup(1'b0), .key(keypad),
        .seg_data(seg_data), .seg_com(seg_com),
        .lcd_e(lcd_e), .lcd_rs(lcd_rs), .lcd_rw(lcd_rw), .lcd_data(lcd_data),
        .stepmotor(motor), .servo(servo), .piezo(piezo),
        .fled_r(fled_r), .fled_g(fled_g), .fled_b(fled_b), .led(led));

    `include "motor_model.vh"

    // LCD 화면 모델
    reg [127:0] screen1 = 0, screen2 = 0;
    integer col = 0, row = 0;
    always @(negedge lcd_e) begin
        if (!lcd_rs) begin
            if (lcd_data == 8'h80) begin row = 0; col = 0; end
            if (lcd_data == 8'hC0) begin row = 1; col = 0; end
        end else if (col < 16) begin
            if (row == 0) screen1[127 - 8*col -: 8] = lcd_data;
            else          screen2[127 - 8*col -: 8] = lcd_data;
            col = col + 1;
        end
    end

    // 7-segment에 보이는 수
    function integer digit_of;
        input [7:0] s;
        case (s)
            8'h3F: digit_of = 0; 8'h06: digit_of = 1; 8'h5B: digit_of = 2; 8'h4F: digit_of = 3;
            8'h66: digit_of = 4; 8'h6D: digit_of = 5; 8'h7D: digit_of = 6; 8'h07: digit_of = 7;
            8'h7F: digit_of = 8; 8'h6F: digit_of = 9; default: digit_of = 0;
        endcase
    endfunction
    integer d4 = 0, d5 = 0, d6 = 0, d7 = 0;
    always @(negedge clk) begin
        if (!seg_com[4]) d4 = digit_of(seg_data);
        if (!seg_com[5]) d5 = digit_of(seg_data);
        if (!seg_com[6]) d6 = digit_of(seg_data);
        if (!seg_com[7]) d7 = digit_of(seg_data);
    end

    integer piezo_edges = 0;
    always @(piezo) piezo_edges = piezo_edges + 1;

    // 키 번호(0~9, 10=*, 11=#) → 핀 위치. 누를 때 튀는 신호를 섞는다.
    task press;
        input integer c;
        integer pin;
        begin
            pin = (c >= 1 && c <= 9) ? c - 1 : (c == 10) ? 9 : (c == 0) ? 10 : 11;
            keypad[pin] = 1; wait_cycles(20); keypad[pin] = 0; wait_cycles(20);
            keypad[pin] = 1; wait_cycles(500);
            keypad[pin] = 0; wait_cycles(500);
        end
    endtask

    task wait_state;
        input [3:0] s;
        integer guard;
        begin
            guard = 0;
            while (dut.state !== s && guard < 400_000) begin @(negedge clk); guard = guard + 1; end
            `CHECK(dut.state === s, "reach state")
        end
    endtask

    task check_screen;
        input [127:0] e1;
        begin
            wait_cycles(300);
            `CHECK(screen1 === e1, "lcd screen")
            if (screen1 !== e1) $display("  got [%0s] want [%0s]", screen1, e1);
        end
    endtask

    task check_balance;
        input integer e;
        begin
            wait_cycles(300);
            `CHECK(d4*1000 + d5*100 + d6*10 + d7 == e, "7-segment balance")
            if (d4*1000 + d5*100 + d6*10 + d7 != e) $display("  got %0d want %0d", d4*1000+d5*100+d6*10+d7, e);
        end
    endtask

    integer bal, w, rounds, edges0;
    reg [127:0] expect_line;

    initial begin
        wait_cycles(2000);   // LCD 전원 대기 + 초기화
        check_screen("MINI CASINO     ");
        check_balance(0);
        dip_start = 1; wait_state(ST_BET_SELECT);
        check_balance(100);

        // 잔액 초과
        press(1); press(5); press(0); press(0); press(11);
        `CHECK(dut.state === ST_NO_MONEY, "no money")
        check_screen("NOT ENOUGH CHIPS");
        edges0 = piezo_edges;
        wait_state(ST_BET_AMOUNT);
        `CHECK(piezo_edges > 0, "warning sound")

        // 20칩 홀 베팅 (현재 종류는 No.1이므로 리셋 후 다시)
        dip_start = 0; dip_rst = 1; wait_cycles(1000);
        `CHECK(dut.state === ST_IDLE, "dip reset")
        dip_start = 1; wait_cycles(1000);
        `CHECK(dut.state === ST_IDLE, "start ignored while reset held")
        dip_rst = 0; wait_cycles(1000);
        `CHECK(dut.state === ST_IDLE, "DIP2 left up does not restart")
        dip_start = 0; wait_cycles(1000); dip_start = 1; wait_state(ST_BET_SELECT);

        press(10); press(2); press(0);
        check_screen("BET: ODD        ");
        `CHECK(screen2 === "AMOUNT: 20      ", "amount on lcd")
        edges0 = piezo_edges;
        press(11);
        wait_state(ST_SPIN);
        check_screen("SPINNING...     ");
        press(5); press(11);   // 스핀 중 입력 무시
        wait_state(ST_RESULT);
        `CHECK(piezo_edges > edges0 + 100, "spin clicks")
        w = dut.win_num;
        `CHECK(motor_pos == w * 20, "roulette stops on winning cell")
        bal = w[0] ? 140 : 80;
        check_balance(bal);
        expect_line = w[0] ? "No.0 WIN!       " : "No.0 LOSE       ";
        expect_line[127 - 8*3 -: 8] = 8'h30 + w;
        check_screen(expect_line);
        `CHECK(fled_g === (w[0] ? 4'hF : 4'h0) && fled_r === (w[0] ? 4'h0 : 4'hF), "result color")
        `CHECK(led === (w[0] ? 8'h01 : 8'h00), "streak led")
        wait_state(ST_BET_SELECT);

        // 스핀 중 리셋 후에도 다음 스핀은 정확한 칸에 선다
        press(2); press(1); press(11);
        wait_state(ST_SPIN); wait_cycles(5000);
        dip_start = 0; dip_rst = 1; wait_cycles(1000);
        `CHECK(dut.state === ST_IDLE, "reset mid-spin")
        w = motor_steps; wait_cycles(3000);
        `CHECK(motor_steps == w, "motor stopped")
        dip_rst = 0; wait_cycles(1000); dip_start = 1; wait_state(ST_BET_SELECT);

        // 게임이 끝날 때까지 전액 홀 베팅
        rounds = 0; bal = 100;
        while (dut.state !== ST_GAME_OVER && dut.state !== ST_JACKPOT && rounds < 12) begin
            press(10);
            press((bal / 100) % 10); press((bal / 10) % 10); press(bal % 10);
            press(11);
            wait_state(ST_RESULT);
            w = dut.win_num;
            `CHECK(motor_pos == w * 20, "cell after each spin")
            bal = w[0] ? bal * 3 : 0;
            check_balance(bal);
            wait_cycles(61_000);
            rounds = rounds + 1;
        end
        if (bal == 0) begin
            `CHECK(dut.state === ST_GAME_OVER, "game over")
            check_screen("GAME OVER       ");
        end else begin
            `CHECK(dut.state === ST_JACKPOT && bal >= 500, "jackpot")
            check_screen("JACKPOT!        ");
        end
        w = motor_steps;
        press(1); press(1); press(11); wait_cycles(5000);
        `CHECK(motor_steps == w && (dut.state === ST_GAME_OVER || dut.state === ST_JACKPOT), "keys ignored at end")
        dip_start = 0; dip_rst = 1; wait_cycles(1000);
        check_screen("MINI CASINO     ");
        check_balance(0);
        finish_tb("tb_top");
    end
endmodule
