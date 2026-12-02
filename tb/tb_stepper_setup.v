// 스텝모터 영점 모드(jog, zero)와 반스텝, 10으로 안 나눠지는 모터의 칸 위치
module tb_stepper_setup;
    `include "tb_util.vh"

    localparam MOTOR_STEPS = 200;
    reg rst = 0, start = 0, jog = 0, zero = 0;
    reg [15:0] jog_n = 0;
    reg [3:0] target = 0;
    wire [3:0] motor;
    wire busy, done;
    stepper #(.CLK_HZ(2_000), .STEPS_PER_REV(MOTOR_STEPS)) dut (
        .clk(clk), .rst(rst), .start(start), .target(target),
        .jog(jog), .jog_n(jog_n), .zero(zero),
        .stepmotor(motor), .busy(busy), .done(done), .click());

    `include "motor_model.vh"

    integer dones = 0;
    always @(posedge clk) if (done) dones = dones + 1;

    task do_jog;
        input [15:0] n;
        begin
            @(negedge clk); jog = 1; jog_n = n;
            @(negedge clk); jog = 0;
            wait (busy === 1'b0); wait_cycles(20);
        end
    endtask

    task spin;
        input [3:0] t;
        begin
            @(negedge clk); target = t; start = 1;
            @(negedge clk); start = 0;
            wait (done === 1'b1); wait_cycles(20);
        end
    endtask

    // 반스텝: 48스텝 모터 -> 96 반스텝, 칸 3 = round(28.8) = 29 반스텝
    reg start_h = 0;
    wire [3:0] motor_h;
    wire done_h;
    stepper #(.CLK_HZ(2_000), .STEPS_PER_REV(48), .HALF_STEP(1)) dut_h (
        .clk(clk), .rst(1'b0), .start(start_h), .target(4'd3),
        .jog(1'b0), .jog_n(16'd0), .zero(1'b0),
        .stepmotor(motor_h), .busy(), .done(done_h), .click());
    function integer hphase;
        input [3:0] p;
        case (p)
            4'b0011: hphase = 0; 4'b0010: hphase = 1; 4'b0110: hphase = 2; 4'b0100: hphase = 3;
            4'b1100: hphase = 4; 4'b1000: hphase = 5; 4'b1001: hphase = 6; 4'b0001: hphase = 7;
            default: hphase = -1;
        endcase
    endfunction
    integer nh = 0, ph = 0, bad_h = 0;
    always @(negedge clk) if (hphase(motor_h) != ph) begin
        if (hphase(motor_h) != (ph + 1) % 8) bad_h = bad_h + 1;
        ph = hphase(motor_h); nh = nh + 1;
    end

    integer s0;
    initial begin
        wait_cycles(50);
        // 1스텝 jog 3번 = 3스텝, done 펄스 없음 (게임에 '회전 끝' 신호를 주지 않음)
        do_jog(1); do_jog(1); do_jog(1);
        `CHECK(motor_steps == 3 && motor_pos == 3 && dones == 0, "jog 1 step x3, no done")
        // 지금 위치를 0번 칸으로
        @(negedge clk); zero = 1; @(negedge clk); zero = 0;
        s0 = motor_steps;
        spin(4);
        `CHECK(motor_steps - s0 == 2 * 200 + 80, "after zero: cell 4 = 80 steps from new origin")
        // 1칸 jog = 20스텝
        s0 = motor_steps; do_jog(20);
        `CHECK(motor_steps - s0 == 20, "one cell jog = 20 steps")
        // 1바퀴 jog = 200스텝
        s0 = motor_steps; do_jog(200);
        `CHECK(motor_steps - s0 == 200, "one revolution jog = 200 steps")
        // 칸 5 다음 칸 4 (jog로 한 칸 간 뒤): 5에서 시작 -> 4는 9칸 앞
        spin(4);
        `CHECK((motor_pos - 3 + 200) % 200 == 80, "cell 4 again after jogs (position kept)")

        @(negedge clk); start_h = 1; @(negedge clk); start_h = 0;
        wait (done_h === 1'b1); wait_cycles(5);
        `CHECK(bad_h == 0, "half-step sequence order")
        `CHECK(nh == 2 * 96 + 29, "half-step cell 3 = 29 of 96")
        finish_tb("tb_stepper_setup");
    end
endmodule
