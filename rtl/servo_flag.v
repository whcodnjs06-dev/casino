// 서보 깃발: 승리하면 올리고, 잭팟이면 흔든다. 주기 20ms
module servo_flag #(
    parameter integer CLK_HZ = 1_000_000
)(
    input  wire       clk,
    input  wire [3:0] state,
    input  wire       win,
    output reg        servo = 1'b0
);
    `include "casino_defs.vh"

    localparam integer FRAME = CLK_HZ / 50;
    localparam integer DOWN  = CLK_HZ / 10_000 * 7;    // 0.7ms
    localparam integer UP    = CLK_HZ / 10_000 * 15;   // 1.5ms
    localparam integer WAVE  = CLK_HZ / 2;             // 0.5초마다 방향 전환

    reg [31:0] frame_cnt = 0;
    reg [31:0] wave_cnt  = 0;
    reg        wave_up   = 1'b0;
    reg [31:0] pulse     = DOWN;

    wire up = (state == ST_RESULT && win) || (state == ST_JACKPOT && wave_up);

    always @(posedge clk) begin
        if (wave_cnt >= WAVE - 1) begin
            wave_cnt <= 0;
            wave_up  <= ~wave_up;
        end else begin
            wave_cnt <= wave_cnt + 1'b1;
        end

        if (frame_cnt >= FRAME - 1) begin
            frame_cnt <= 0;
            pulse     <= up ? UP : DOWN;   // 펄스 폭은 주기 경계에서만 바꾼다
        end else begin
            frame_cnt <= frame_cnt + 1'b1;
        end
        servo <= (frame_cnt < pulse);
    end
endmodule
