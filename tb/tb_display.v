// 7-segment, LCD 문구, LCD 컨트롤러
module tb_display;
    `include "tb_util.vh"
    `include "casino_defs.vh"

    reg  [15:0] bcd = 16'h0100;
    wire [7:0]  seg_data, seg_com;
    seg7_display #(.CLK_HZ(20_000)) u_seg (.clk(clk), .bcd(bcd), .seg_data(seg_data), .seg_com(seg_com));

    reg  [3:0]  state = ST_IDLE, bet_num = 7, win_num = 7;
    reg  [1:0]  bet_type = BT_NUM;
    reg  [11:0] amount_bcd = 12'h020;
    reg         win = 1;
    wire [127:0] line1, line2;
    lcd_text u_text (.state(state), .bet_type(bet_type), .bet_num(bet_num), .amount_bcd(amount_bcd),
                     .win_num(win_num), .win(win), .line1(line1), .line2(line2));

    wire lcd_e, lcd_rs, lcd_rw;
    wire [7:0] lcd_data;
    lcd_ctrl #(.CLK_HZ(20_000)) u_lcd (.clk(clk), .line1(line1), .line2(line2),
        .lcd_e(lcd_e), .lcd_rs(lcd_rs), .lcd_rw(lcd_rw), .lcd_data(lcd_data));

    // LCD는 E의 하강 에지에서 데이터를 읽는다
    reg [8:0] bytes [0:199];
    integer nbytes = 0;
    always @(negedge lcd_e) if ($time > 0 && nbytes < 200) begin   // 시각 0의 초기화는 제외
        bytes[nbytes] = {lcd_rs, lcd_data};
        nbytes = nbytes + 1;
    end

    reg [7:0] shown [0:7];
    integer i, k, low;
    always @(negedge clk) begin
        low = 0;
        for (k = 0; k < 8; k = k + 1) if (seg_com[k] === 1'b0) begin low = low + 1; shown[k] = seg_data; end
        if (low > 1) begin errors = errors + 1; $display("FAIL two digits selected"); end
    end

    task clear_shown;
        for (i = 0; i < 8; i = i + 1) shown[i] = 8'h00;
    endtask

    task text;
        input [3:0]   s;
        input [127:0] e1, e2;
        begin
            state = s; #1;
            `CHECK(line1 === e1, "lcd line1")
            `CHECK(line2 === e2, "lcd line2")
            if (line1 !== e1 || line2 !== e2) $display("  got [%0s][%0s] want [%0s][%0s]", line1, line2, e1, e2);
        end
    endtask

    initial begin
        clear_shown; wait_cycles(500);
        `CHECK(shown[7] === 8'h3F && shown[6] === 8'h3F && shown[5] === 8'h06, "shows 100")
        `CHECK(shown[4] === 8'h00 && shown[0] === 8'h00, "leading zero blank")
        bcd = 16'h4990; wait_cycles(100); clear_shown; wait_cycles(500);
        `CHECK(shown[4] === 8'h66 && shown[5] === 8'h6F && shown[6] === 8'h6F && shown[7] === 8'h3F, "shows 4990")
        bcd = 16'h0000; wait_cycles(100); clear_shown; wait_cycles(500);
        `CHECK(shown[7] === 8'h3F && shown[6] === 8'h00 && shown[5] === 8'h00, "shows single 0")

        text(ST_IDLE,       "MINI CASINO     ", "                ");
        text(ST_BET_SELECT, "SELECT YOUR BET ", "0-9 *:ODD #:EVEN");
        text(ST_BET_AMOUNT, "BET: No.7       ", "AMOUNT: 20      ");
        bet_type = BT_ODD; amount_bcd = 12'h000;
        text(ST_BET_AMOUNT, "BET: ODD        ", "AMOUNT: 0       ");
        bet_type = BT_EVEN; amount_bcd = 12'h999;
        text(ST_BET_AMOUNT, "BET: EVEN       ", "AMOUNT: 999     ");
        amount_bcd = 12'h005;
        text(ST_BET_AMOUNT, "BET: EVEN       ", "AMOUNT: 5       ");
        text(ST_NO_MONEY,   "NOT ENOUGH CHIPS", "                ");
        text(ST_SPIN,       "SPINNING...     ", "BET: EVEN       ");
        text(ST_RESULT,     "No.7 WIN!       ", "                ");
        win = 0; win_num = 0;
        text(ST_RESULT,     "No.0 LOSE       ", "                ");
        text(ST_GAME_OVER,  "GAME OVER       ", "RESET: DIP1     ");
        text(ST_JACKPOT,    "JACKPOT!        ", "RESET: DIP1     ");

        state = ST_IDLE; wait_cycles(3000);
        `CHECK(nbytes >= 40, "lcd bytes sent")
        `CHECK(lcd_rw === 0, "write only")
        `CHECK(bytes[0] === 9'h038 && bytes[1] === 9'h038 && bytes[2] === 9'h038, "function set")
        `CHECK(bytes[3] === 9'h00C && bytes[4] === 9'h001 && bytes[5] === 9'h006, "display on, clear, entry")
        `CHECK(bytes[6] === 9'h080, "line1 address")
        `CHECK(bytes[7] === {1'b1, 8'h4D} && bytes[8] === {1'b1, 8'h49}, "M I")
        `CHECK(bytes[23] === 9'h0C0, "line2 address")
        `CHECK(bytes[24] === {1'b1, 8'h20} && bytes[39] === {1'b1, 8'h20}, "line2 spaces")
        // 새로고침 반복
        for (i = 40; i + 34 <= nbytes; i = i + 34) `CHECK(bytes[i] === 9'h080, "refresh loops")
        finish_tb("tb_display");
    end
endmodule
