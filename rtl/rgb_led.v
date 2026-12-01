// Full color LED 4개: 승리 초록, 패배 빨강, 파산 빨강 깜빡임, 잭팟 무지개
module rgb_led #(
    parameter integer CLK_HZ = 1_000_000
)(
    input  wire       clk,
    input  wire [3:0] state,
    input  wire       win,
    output reg  [3:0] fled_r,
    output reg  [3:0] fled_g,
    output reg  [3:0] fled_b
);
    `include "casino_defs.vh"

    localparam integer STEP = (CLK_HZ / 4 > 0) ? CLK_HZ / 4 : 1;   // 0.25초

    reg [31:0] cnt   = 0;
    reg [2:0]  color = 0;       // 0~5 순환
    reg        blink = 1'b1;

    always @(posedge clk) begin
        if (cnt == STEP - 1) begin
            cnt   <= 0;
            blink <= ~blink;
            color <= (color == 3'd5) ? 3'd0 : color + 1'b1;
        end else begin
            cnt <= cnt + 1'b1;
        end
    end

    function [2:0] hue;          // {r, g, b}
        input [3:0] n;
        case ((n >= 4'd6) ? n - 4'd6 : n)
            4'd0:    hue = 3'b100;
            4'd1:    hue = 3'b110;
            4'd2:    hue = 3'b010;
            4'd3:    hue = 3'b011;
            4'd4:    hue = 3'b001;
            default: hue = 3'b101;
        endcase
    endfunction

    integer i;
    reg [2:0] h;
    always @(*) begin
        fled_r = 4'h0;
        fled_g = 4'h0;
        fled_b = 4'h0;
        h      = 3'b000;
        case (state)
            ST_RESULT:
                if (win) fled_g = 4'hF;
                else     fled_r = 4'hF;
            ST_GAME_OVER:
                fled_r = {4{blink}};
            ST_JACKPOT:
                for (i = 0; i < 4; i = i + 1) begin
                    h = hue({1'b0, color} + i[3:0]);
                    fled_r[i] = h[2];
                    fled_g[i] = h[1];
                    fled_b[i] = h[0];
                end
            default: ;
        endcase
    end
endmodule
