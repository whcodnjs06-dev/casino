// 채터링 제거 + 엣지 검출, 키패드 d2b
module tb_input;
    `include "tb_util.vh"

    reg din = 0;
    wire level, rise;
    debounce #(.CLK_HZ(20_000)) u_db (.clk(clk), .din(din), .level(level), .rise(rise)); // 안정 시간 200클럭

    reg  [11:0] keys = 0;
    wire        valid;
    wire [3:0]  code;
    keypad_enc u_enc (.rise(keys), .valid(valid), .code(code));

    integer pulses = 0;
    always @(posedge clk) if (rise) pulses = pulses + 1;

    integer i;
    reg [3:0] expected;

    initial begin
        wait_cycles(10);
        `CHECK(level === 0 && pulses == 0, "debounce initial")
        // 눌리는 동안 튐: 안정 시간보다 짧은 펄스는 무시
        for (i = 0; i < 6; i = i + 1) begin din = 1; wait_cycles(50); din = 0; wait_cycles(30); end
        `CHECK(level === 0 && pulses == 0, "bounce ignored")
        din = 1; wait_cycles(1000);
        `CHECK(level === 1 && pulses == 1, "one pulse per press")
        // 떼는 동안 튐
        for (i = 0; i < 6; i = i + 1) begin din = 0; wait_cycles(50); din = 1; wait_cycles(30); end
        `CHECK(level === 1 && pulses == 1, "release bounce ignored")
        din = 0; wait_cycles(1000);
        `CHECK(level === 0 && pulses == 1, "release gives no pulse")
        din = 1; wait_cycles(1000);
        `CHECK(pulses == 2, "second press")

        keys = 0; #1;
        `CHECK(valid === 0, "no key")
        for (i = 0; i < 12; i = i + 1) begin
            keys = 12'd1 << i; #1;
            expected = (i < 9) ? i + 1 : (i == 9) ? 4'd10 : (i == 10) ? 4'd0 : 4'd11;
            `CHECK(valid === 1 && code === expected, "key encode")
        end
        keys = 12'b0000_0001_0100; #1; // 동시에 눌리면 번호가 낮은 키 하나만
        `CHECK(valid === 1 && code === 4'd3, "key priority")
        finish_tb("tb_input");
    end
endmodule
