// 채터링 제거 + 상승 엣지 검출. 입력이 10ms 동안 같아야 level에 반영한다.
module debounce #(
    parameter integer CLK_HZ = 1_000_000
)(
    input  wire clk,
    input  wire din,
    output reg  level = 1'b0,
    output reg  rise  = 1'b0    // 눌린 순간 1클럭
);
    localparam integer STABLE = (CLK_HZ / 100 > 0) ? CLK_HZ / 100 : 1;

    reg sync0 = 1'b0, sync1 = 1'b0;   // 비동기 입력 동기화
    reg [31:0] cnt = 0;

    always @(posedge clk) begin
        sync0 <= din;
        sync1 <= sync0;
        rise  <= 1'b0;
        if (sync1 == level) begin
            cnt <= 0;
        end else if (cnt == STABLE - 1) begin
            cnt   <= 0;
            level <= sync1;
            rise  <= sync1;
        end else begin
            cnt <= cnt + 1'b1;
        end
    end
endmodule
