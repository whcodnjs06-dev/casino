// 피에조 효과음: 사건마다 정해진 음표를 차례로 연주. 회전 중에는 짧은 클릭음
module piezo_sfx #(
    parameter integer CLK_HZ = 1_000_000
)(
    input  wire clk,
    input  wire rst,
    input  wire ev_nomoney,
    input  wire ev_win,
    input  wire ev_lose,
    input  wire ev_gameover,
    input  wire ev_jackpot,
    input  wire click,
    output reg  piezo = 1'b0
);
    localparam [2:0] S_NONE = 3'd0, S_CLICK = 3'd1, S_WARN = 3'd2,
                     S_WIN = 3'd3, S_LOSE = 3'd4, S_OVER = 3'd5, S_JACK = 3'd6;

    localparam integer MS = (CLK_HZ / 1000 > 0) ? CLK_HZ / 1000 : 1;

    // 주파수의 반주기(클럭 수)
    `define HP(f) ((CLK_HZ / (2 * (f)) > 0) ? CLK_HZ / (2 * (f)) : 1)

    reg [2:0]  sfx  = S_NONE;
    reg [3:0]  idx  = 0;
    reg [31:0] dur  = 0;
    reg [31:0] tone = 0;

    // 현재 음표: half = 0이면 쉼표, ms = 0이면 끝
    reg [31:0] half;
    reg [9:0]  ms;

    `define NOTE(h, m) begin half = (h); ms = (m); end

    always @(*) begin
        half = 0;
        ms   = 0;
        case (sfx)
            S_CLICK: if (idx == 0) `NOTE(`HP(2000), 5)
            S_WARN: case (idx)
                4'd0: `NOTE(`HP(220), 200)
                4'd1: `NOTE(0, 100)
                4'd2: `NOTE(`HP(220), 400)
                default: ;
            endcase
            S_WIN: case (idx)                      // 승리 팡파레 (약 2.4초, 결과 연출 3초 안)
                4'd0:  `NOTE(`HP(523), 120)        // C5
                4'd1:  `NOTE(`HP(659), 120)        // E5
                4'd2:  `NOTE(`HP(784), 120)        // G5
                4'd3:  `NOTE(`HP(1047), 240)       // C6
                4'd4:  `NOTE(0, 60)
                4'd5:  `NOTE(`HP(784), 120)        // G5
                4'd6:  `NOTE(`HP(1047), 360)       // C6
                4'd7:  `NOTE(0, 80)
                4'd8:  `NOTE(`HP(880), 140)        // A5
                4'd9:  `NOTE(`HP(988), 140)        // B5
                4'd10: `NOTE(`HP(1047), 140)       // C6
                4'd11: `NOTE(`HP(1319), 140)       // E6
                4'd12: `NOTE(`HP(1568), 600)       // G6 길게
                default: ;
            endcase
            S_LOSE: case (idx)                     // "빠바바밤~" 풀죽은 트롬본 (약 1.9초)
                4'd0:  `NOTE(`HP(392), 260)        // G4
                4'd1:  `NOTE(0, 60)
                4'd2:  `NOTE(`HP(370), 260)        // F#4
                4'd3:  `NOTE(0, 60)
                4'd4:  `NOTE(`HP(349), 260)        // F4
                4'd5:  `NOTE(0, 60)
                4'd6:  `NOTE(`HP(330), 110)        // E4~D#4 떨림
                4'd7:  `NOTE(`HP(311), 110)
                4'd8:  `NOTE(`HP(330), 110)
                4'd9:  `NOTE(`HP(311), 110)
                4'd10: `NOTE(`HP(330), 110)
                4'd11: `NOTE(`HP(311), 110)
                4'd12: `NOTE(`HP(294), 450)        // D4 길게
                default: ;
            endcase
            S_OVER: case (idx)
                4'd0: `NOTE(`HP(392), 300)
                4'd1: `NOTE(`HP(330), 300)
                4'd2: `NOTE(`HP(262), 300)
                4'd3: `NOTE(0, 100)
                4'd4: `NOTE(`HP(196), 700)
                default: ;
            endcase
            S_JACK: case (idx)                     // 승리 멜로디
                4'd0: `NOTE(`HP(523), 120)
                4'd1: `NOTE(`HP(659), 120)
                4'd2: `NOTE(`HP(784), 120)
                4'd3: `NOTE(`HP(1047), 240)
                4'd4: `NOTE(`HP(784), 120)
                4'd5: `NOTE(`HP(1047), 240)
                4'd6: `NOTE(0, 100)
                4'd7: `NOTE(`HP(880), 160)
                4'd8: `NOTE(`HP(988), 160)
                4'd9: `NOTE(`HP(1047), 500)
                default: ;
            endcase
            default: ;
        endcase
    end

    wire [2:0] request = ev_jackpot  ? S_JACK  :
                         ev_gameover ? S_OVER  :
                         ev_win      ? S_WIN   :
                         ev_lose     ? S_LOSE  :
                         ev_nomoney  ? S_WARN  :
                         click       ? S_CLICK : S_NONE;

    always @(posedge clk) begin
        if (rst) begin
            sfx <= S_NONE; idx <= 0; dur <= 0; tone <= 0; piezo <= 1'b0;
        end else if (request != S_NONE) begin
            sfx <= request; idx <= 0; dur <= 0; tone <= 0; piezo <= 1'b0;
        end else if (sfx == S_NONE) begin
            piezo <= 1'b0;
        end else if (ms == 0) begin
            sfx <= S_NONE; piezo <= 1'b0;
        end else if (dur >= ms * MS - 1) begin
            idx <= idx + 1'b1; dur <= 0; tone <= 0; piezo <= 1'b0;
        end else begin
            dur <= dur + 1'b1;
            if (half == 0) begin
                piezo <= 1'b0;
            end else if (tone >= half - 1) begin
                tone  <= 0;
                piezo <= ~piezo;
            end else begin
                tone <= tone + 1'b1;
            end
        end
    end

    `undef HP
    `undef NOTE
endmodule
