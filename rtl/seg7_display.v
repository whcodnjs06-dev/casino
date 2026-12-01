// 8자리 7-segment 중 오른쪽 4자리(S4~S7)에 BCD 값을 스캔 표시. 앞자리 0은 끈다.
// seg_data[0]=a ... [6]=g, [7]=dp / seg_com은 0인 자리가 선택된다.
module seg7_display #(
    parameter integer CLK_HZ = 1_000_000,
    parameter integer SEG_ACTIVE_HIGH = 1     // 보드에서 반전되어 보이면 0으로
)(
    input  wire        clk,
    input  wire [15:0] bcd,
    output reg  [7:0]  seg_data,
    output reg  [7:0]  seg_com
);
    localparam integer SCAN = (CLK_HZ / 1000 > 0) ? CLK_HZ / 1000 : 1;   // 자리당 1ms

    reg [31:0] cnt = 0;
    reg [1:0]  pos = 0;   // 0 = 천의 자리(S4) ... 3 = 일의 자리(S7)

    always @(posedge clk) begin
        if (cnt == SCAN - 1) begin
            cnt <= 0;
            pos <= pos + 1'b1;
        end else begin
            cnt <= cnt + 1'b1;
        end
    end

    reg [3:0] digit;
    reg       blank;
    always @(*) begin
        case (pos)
            2'd0:    begin digit = bcd[15:12]; blank = (bcd[15:12] == 0); end
            2'd1:    begin digit = bcd[11:8];  blank = (bcd[15:8]  == 0); end
            2'd2:    begin digit = bcd[7:4];   blank = (bcd[15:4]  == 0); end
            default: begin digit = bcd[3:0];   blank = 1'b0;              end
        endcase
    end

    reg [7:0] pattern;
    always @(*) begin
        case (digit)
            4'd0: pattern = 8'h3F;
            4'd1: pattern = 8'h06;
            4'd2: pattern = 8'h5B;
            4'd3: pattern = 8'h4F;
            4'd4: pattern = 8'h66;
            4'd5: pattern = 8'h6D;
            4'd6: pattern = 8'h7D;
            4'd7: pattern = 8'h07;
            4'd8: pattern = 8'h7F;
            4'd9: pattern = 8'h6F;
            default: pattern = 8'h00;
        endcase
        if (blank) pattern = 8'h00;
        seg_data = SEG_ACTIVE_HIGH ? pattern : ~pattern;
        seg_com  = ~(8'b0001_0000 << pos);
    end
endmodule
