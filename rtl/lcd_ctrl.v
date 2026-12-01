// HD44780 문자 LCD (8비트, 쓰기 전용). 초기화 후 두 줄을 계속 새로 쓴다.
// 한 바이트 = 3단위(준비, E=1, E=0). 단위 = 50us 이상
module lcd_ctrl #(
    parameter integer CLK_HZ = 1_000_000
)(
    input  wire         clk,
    input  wire [127:0] line1,
    input  wire [127:0] line2,
    output reg          lcd_e    = 1'b0,
    output reg          lcd_rs   = 1'b0,
    output wire         lcd_rw,
    output reg  [7:0]   lcd_data = 8'h00
);
    localparam integer UNIT      = (CLK_HZ / 20_000 > 0) ? CLK_HZ / 20_000 : 1;
    localparam integer PWR_WAIT  = 800;   // 전원 인가 후 40ms
    localparam integer INIT_WAIT = 100;   // 초기화 명령 뒤 5ms

    // 0~5: 초기화, 6: 1행 주소, 7~22: 1행, 23: 2행 주소, 24~39: 2행
    reg [5:0]  step  = 0;
    reg [1:0]  phase = 0;
    reg [31:0] ucnt  = 0;
    reg [9:0]  hold  = PWR_WAIT;
    wire tick = (ucnt == UNIT - 1);

    wire [5:0] col = (step < 6'd23) ? step - 6'd7 : step - 6'd24;
    wire [7:0] ch  = (step < 6'd23) ? line1[127 - 8*col[3:0] -: 8]
                                    : line2[127 - 8*col[3:0] -: 8];

    wire rs = (step > 6'd6) && (step != 6'd23);   // 1: 글자, 0: 명령
    wire [7:0] value =
        (step <= 6'd2)  ? 8'h38 :   // 8비트, 2행
        (step == 6'd3)  ? 8'h0C :   // 화면 켜기, 커서 끄기
        (step == 6'd4)  ? 8'h01 :   // 화면 지우기
        (step == 6'd5)  ? 8'h06 :   // 주소 자동 증가
        (step == 6'd6)  ? 8'h80 :   // 1행 주소
        (step == 6'd23) ? 8'hC0 :   // 2행 주소
                          ch;

    always @(posedge clk) begin
        ucnt <= tick ? 0 : ucnt + 1'b1;
        if (tick) begin
            if (hold != 0) begin
                hold <= hold - 1'b1;
            end else begin
                case (phase)
                    2'd0: begin lcd_rs <= rs; lcd_data <= value; phase <= 2'd1; end
                    2'd1: begin lcd_e <= 1'b1; phase <= 2'd2; end
                    default: begin
                        lcd_e <= 1'b0;
                        phase <= 2'd0;
                        if (step < 6'd6) hold <= INIT_WAIT;
                        step <= (step == 6'd39) ? 6'd6 : step + 1'b1;
                    end
                endcase
            end
        end
    end

    assign lcd_rw = 1'b0;
endmodule
