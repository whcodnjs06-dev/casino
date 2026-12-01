// 키 진단용: KEY01~KEY12 핀의 현재 값을 LCD에 그대로 보여준다.
// 1행 "KEY:123456789ABC" (A=KEY10, B=KEY11, C=KEY12), 2행 "NOW:" + 각 핀의 0/1
// 모든 키 핀은 입력으로만 쓴다.
module key_test #(
    parameter integer CLK_HZ = 1_000_000
)(
    input  wire        clk,
    input  wire [11:0] key,
    output wire        lcd_e,
    output wire        lcd_rs,
    output wire        lcd_rw,
    output wire [7:0]  lcd_data,
    output wire [7:0]  led            // KEY01~KEY08
);
    wire [11:0] level;
    wire [95:0] bits;                 // 글자 12개, KEY01이 가장 왼쪽

    genvar i;
    generate
        for (i = 0; i < 12; i = i + 1) begin : g_key
            debounce #(.CLK_HZ(CLK_HZ)) u_db (.clk(clk), .din(key[i]), .level(level[i]), .rise());
            assign bits[95 - 8*i -: 8] = level[i] ? "1" : "0";
        end
    endgenerate

    lcd_ctrl #(.CLK_HZ(CLK_HZ)) u_lcd (
        .clk(clk), .line1("KEY:123456789ABC"), .line2({"NOW:", bits}),
        .lcd_e(lcd_e), .lcd_rs(lcd_rs), .lcd_rw(lcd_rw), .lcd_data(lcd_data));

    assign led = level[7:0];
endmodule
