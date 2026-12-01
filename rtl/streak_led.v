// LED 8개: 연승 횟수만큼 켠다. 잭팟이면 한 칸씩 흐른다.
module streak_led #(
    parameter integer CLK_HZ = 1_000_000
)(
    input  wire       clk,
    input  wire [3:0] state,
    input  wire [3:0] streak,
    output wire [7:0] led
);
    `include "casino_defs.vh"

    localparam integer STEP = (CLK_HZ / 8 > 0) ? CLK_HZ / 8 : 1;

    reg [31:0] cnt = 0;
    reg [2:0]  pos = 0;

    always @(posedge clk) begin
        if (cnt == STEP - 1) begin
            cnt <= 0;
            pos <= pos + 1'b1;
        end else begin
            cnt <= cnt + 1'b1;
        end
    end

    wire [8:0] bar = (9'd1 << streak) - 9'd1;
    assign led = (state == ST_JACKPOT) ? (8'd1 << pos) : bar[7:0];
endmodule
