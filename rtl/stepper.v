// 룰렛 스텝모터: 목표 칸까지 감속하며 회전
// stepmotor[0]=A, [1]=B, [2]=/A, [3]=/B
// pos/phase는 리셋해도 지우지 않는다. 룰렛이 실제로 그 위치에 있기 때문.
//
// 칸 위치 계산 (스텝 단위, 시간이 아니라 "스텝 개수"가 위치를 정한다)
//   REV       = 한 바퀴 스텝 수 = STEPS_PER_REV (HALF_STEP=1이면 x2)
//   칸 n 위치 = round(n * REV / 10)         예) REV=200 -> 0, 20, 40, ... 180
//   회전 스텝 = EXTRA_REVS*REV + (목표 - 현재 + REV) mod REV
//   매번 "절대 위치 표"에서 목표를 찾으므로 10으로 안 나눠떨어져도 오차가 쌓이지 않는다.
//   클럭은 스텝 간격(속도)만 정한다: BASE = CLK_HZ/250 클럭 = 4ms/스텝.
//
// 셋업(영점) 기능: 게임이 멈춰 있을 때만 받는다
//   jog + jog_n : jog_n 스텝만큼 천천히 이동 (1스텝 미세 조정, 1칸, 1바퀴 시험)
//   zero        : 지금 위치를 0번 칸으로 정한다
module stepper #(
    parameter integer CLK_HZ        = 1_000_000,
    parameter integer STEPS_PER_REV = 200,   // 모터 사양의 한 바퀴 풀스텝 수 (1.8도 모터 = 200)
    parameter integer EXTRA_REVS    = 2,
    parameter integer HALF_STEP     = 0      // 1이면 1-2상 여자(반스텝): 분해능 2배
)(
    input  wire        clk,
    input  wire        rst,           // 회전 중단
    input  wire        start,
    input  wire [3:0]  target,        // 0~9
    input  wire        jog,           // 셋업: jog_n 스텝 이동 (1클럭 펄스)
    input  wire [15:0] jog_n,
    input  wire        zero,          // 셋업: 현재 위치 = 0번 칸
    output wire [3:0]  stepmotor,
    output reg         busy  = 1'b0,
    output reg         done  = 1'b0,  // 회전 완료 1클럭 (jog 이동은 done 없음)
    output reg         click = 1'b0   // 반 칸마다 1클럭 (회전음)
);
    localparam integer REV   = (HALF_STEP != 0) ? STEPS_PER_REV * 2 : STEPS_PER_REV;
    // 가장 빠른 속도의 스텝 간격 (4ms). 모터가 못 돌면 이 값을 키운다. 반스텝이면 절반 간격.
    localparam integer BASE0 = (HALF_STEP != 0) ? CLK_HZ / 500 : CLK_HZ / 250;
    localparam integer BASE  = (BASE0 > 0) ? BASE0 : 1;
    localparam integer CLICK = (REV / 20 > 0) ? REV / 20 : 1;

    // 칸 n의 스텝 위치 = round(n * REV / 10)
    function integer cell_step;
        input integer n;
        cell_step = (n * REV + 5) / 10;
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

    reg [15:0] pos       = 0;   // 룰렛의 현재 스텝 위치 (0 ~ REV-1)
    reg [2:0]  phase     = 0;
    reg [15:0] remaining = 0;
    reg [15:0] click_cnt = 0;
    reg [31:0] timer     = 0;
    reg        jogging   = 1'b0;

    // 남은 스텝이 줄수록 간격을 늘려 감속 (jog는 항상 느리게)
    wire [31:0] interval = jogging                ? BASE * 8 :
                           (remaining > REV / 2)  ? BASE :
                           (remaining > REV / 4)  ? BASE * 2 :
                           (remaining > REV / 8)  ? BASE * 3 :
                           (remaining > REV / 20) ? BASE * 5 : BASE * 8;

    always @(posedge clk) begin
        done  <= 1'b0;
        click <= 1'b0;
        if (rst) begin
            busy      <= 1'b0;
            remaining <= 0;
        end else if (!busy) begin
            if (start) begin
                busy      <= 1'b1;
                jogging   <= 1'b0;
                timer     <= 0;
                click_cnt <= 0;
                remaining <= EXTRA_REVS * REV +
                             ((target_pos >= pos) ? target_pos - pos
                                                  : target_pos + REV - pos);
            end else if (jog && jog_n != 0) begin
                busy      <= 1'b1;
                jogging   <= 1'b1;
                timer     <= 0;
                click_cnt <= 0;
                remaining <= jog_n;
            end else if (zero) begin
                pos <= 0;
            end
        end else if (remaining == 0) begin
            // 마지막 스텝 뒤 한 간격 기다린 다음 완료
            if (timer >= BASE * 8 - 1) begin
                busy <= 1'b0;
                done <= !jogging;
            end else begin
                timer <= timer + 1'b1;
            end
        end else if (timer >= interval - 1) begin
            timer     <= 0;
            remaining <= remaining - 1'b1;
            phase     <= (HALF_STEP != 0) ? phase + 1'b1 : {1'b0, phase[1:0] + 2'd1};
            pos       <= (pos == REV - 1) ? 16'd0 : pos + 1'b1;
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

    // 2상 여자(풀스텝): 항상 코일 2개 / 1-2상 여자(반스텝): 1개, 2개 번갈아
    reg [3:0] pattern;
    always @(*) begin
        if (HALF_STEP != 0) begin
            case (phase)
                3'd0: pattern = 4'b0011;   // A, B
                3'd1: pattern = 4'b0010;   // B
                3'd2: pattern = 4'b0110;   // B, /A
                3'd3: pattern = 4'b0100;   // /A
                3'd4: pattern = 4'b1100;   // /A, /B
                3'd5: pattern = 4'b1000;   // /B
                3'd6: pattern = 4'b1001;   // /B, A
                default: pattern = 4'b0001;// A
            endcase
        end else begin
            case (phase[1:0])
                2'd0: pattern = 4'b0011;   // A, B
                2'd1: pattern = 4'b0110;   // B, /A
                2'd2: pattern = 4'b1100;   // /A, /B
                default: pattern = 4'b1001;// /B, A
            endcase
        end
    end
    assign stepmotor = pattern;
endmodule
