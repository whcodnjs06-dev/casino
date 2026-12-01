// 룰렛 스텝모터: 목표 칸까지 감속하며 회전 (2상 여자)
// stepmotor[0]=A, [1]=B, [2]=/A, [3]=/B
// pos/phase는 리셋해도 지우지 않는다. 룰렛이 실제로 그 위치에 있기 때문.
module stepper #(
    parameter integer CLK_HZ        = 1_000_000,
    parameter integer STEPS_PER_REV = 200,
    parameter integer EXTRA_REVS    = 2
)(
    input  wire       clk,
    input  wire       rst,           // 회전 중단
    input  wire       start,
    input  wire [3:0] target,        // 0~9
    output wire [3:0] stepmotor,
    output reg        busy  = 1'b0,
    output reg        done  = 1'b0,  // 회전 완료 1클럭
    output reg        click = 1'b0   // 반 칸마다 1클럭 (회전음)
);
    // 가장 빠른 속도의 스텝 간격 (4ms). 모터가 못 돌면 이 값을 키운다.
    localparam integer BASE  = (CLK_HZ / 250 > 0) ? CLK_HZ / 250 : 1;
    localparam integer CLICK = (STEPS_PER_REV / 20 > 0) ? STEPS_PER_REV / 20 : 1;

    // 칸 n의 스텝 위치 = round(n * STEPS_PER_REV / 10)
    function integer cell_step;
        input integer n;
        cell_step = (n * STEPS_PER_REV + 5) / 10;
    endfunction

    reg [15:0] target_pos;
    always @(*) begin
        case (target)
            4'd0: target_pos = cell_step(0);
            4'd1: target_pos = cell_step(1);
            4'd2: target_pos = cell_step(2);
            4'd3: target_pos = cell_step(3);
            4'd4: target_pos = cell_step(4);
            4'd5: target_pos = cell_step(5);
            4'd6: target_pos = cell_step(6);
            4'd7: target_pos = cell_step(7);
            4'd8: target_pos = cell_step(8);
            4'd9: target_pos = cell_step(9);
            default: target_pos = 16'd0;
        endcase
    end

    reg [15:0] pos       = 0;   // 룰렛의 현재 스텝 위치
    reg [1:0]  phase     = 0;
    reg [15:0] remaining = 0;
    reg [15:0] click_cnt = 0;
    reg [31:0] timer     = 0;

    // 남은 스텝이 줄수록 간격을 늘려 감속
    wire [31:0] interval = (remaining > STEPS_PER_REV / 2)  ? BASE :
                           (remaining > STEPS_PER_REV / 4)  ? BASE * 2 :
                           (remaining > STEPS_PER_REV / 8)  ? BASE * 3 :
                           (remaining > STEPS_PER_REV / 20) ? BASE * 5 : BASE * 8;

    always @(posedge clk) begin
        done  <= 1'b0;
        click <= 1'b0;
        if (rst) begin
            busy      <= 1'b0;
            remaining <= 0;
        end else if (!busy) begin
            if (start) begin
                busy      <= 1'b1;
                timer     <= 0;
                click_cnt <= 0;
                remaining <= EXTRA_REVS * STEPS_PER_REV +
                             ((target_pos >= pos) ? target_pos - pos
                                                  : target_pos + STEPS_PER_REV - pos);
            end
        end else if (remaining == 0) begin
            // 마지막 스텝 뒤 한 간격 기다린 다음 완료
            if (timer >= BASE * 8 - 1) begin
                busy <= 1'b0;
                done <= 1'b1;
            end else begin
                timer <= timer + 1'b1;
            end
        end else if (timer >= interval - 1) begin
            timer     <= 0;
            remaining <= remaining - 1'b1;
            phase     <= phase + 1'b1;
            pos       <= (pos == STEPS_PER_REV - 1) ? 16'd0 : pos + 1'b1;
            if (click_cnt == CLICK - 1) begin
                click_cnt <= 0;
                click     <= 1'b1;
            end else begin
                click_cnt <= click_cnt + 1'b1;
            end
        end else begin
            timer <= timer + 1'b1;
        end
    end

    assign stepmotor = (phase == 2'd0) ? 4'b0011 :   // A, B
                       (phase == 2'd1) ? 4'b0110 :   // B, /A
                       (phase == 2'd2) ? 4'b1100 :   // /A, /B
                                         4'b1001;    // /B, A
endmodule
