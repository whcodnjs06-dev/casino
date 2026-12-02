// 스텝모터: 목표 칸 정지, 감속, 스핀 중 리셋
module tb_stepper;
    `include "tb_util.vh"

    localparam MOTOR_STEPS = 200;
    reg rst = 0, start = 0;
    reg [3:0] target = 0;
    wire [3:0] motor;
    wire busy, done, click;
    stepper #(.CLK_HZ(2_000), .STEPS_PER_REV(MOTOR_STEPS)) dut (
        .clk(clk), .rst(rst), .start(start), .target(target), .jog(1'b0), .jog_n(16'd0), .zero(1'b0),
        .stepmotor(motor), .busy(busy), .done(done), .click(click));

    // 10으로 나누어떨어지지 않는 경우
    reg start48 = 0;
    wire [3:0] motor48;
    wire done48;
    stepper #(.CLK_HZ(2_000), .STEPS_PER_REV(48)) dut48 (
        .clk(clk), .rst(1'b0), .start(start48), .target(target), .jog(1'b0), .jog_n(16'd0), .zero(1'b0),
        .stepmotor(motor48), .busy(), .done(done48), .click());

    `include "motor_model.vh"

    integer dones = 0, clicks = 0, last_step_t = 0, first_gap = 0, last_gap = 0, prev_steps = 0;
    always @(posedge clk) begin
        if (done) dones = dones + 1;
        if (click) clicks = clicks + 1;
    end
    always @(motor) begin
        last_gap = $time - last_step_t;
        if (motor_steps == prev_steps + 1) first_gap = last_gap;  // 두 번째 스텝의 간격
        last_step_t = $time;
    end

    integer before;

    task spin;
        input [3:0] t;
        begin
            before = motor_steps; prev_steps = motor_steps + 1; dones = 0; clicks = 0;
            @(negedge clk); target = t; start = 1;
            @(negedge clk); start = 0; target = 4'd9;   // 시작 후 target 변화는 무시
            wait (done === 1'b1);
            wait_cycles(300);
            `CHECK(dones == 1 && busy === 0, "one done pulse")
            `CHECK(motor_pos == t * 20, "stops on target cell")
            `CHECK(motor_steps - before >= 400 && motor_steps - before < 600, "2 extra revolutions")
            `CHECK(last_gap >= 4 * first_gap, "decelerates")
            `CHECK(clicks >= 40, "clicks while spinning")
        end
    endtask

    integer n48 = 0, ph48 = 0;
    always @(negedge clk) if (motor48 !== 4'bxxxx && phase_of(motor48) != ph48) begin
        ph48 = phase_of(motor48); n48 = n48 + 1;
    end

    initial begin
        wait_cycles(100);
        `CHECK(motor === 4'b0011 && motor_steps == 0 && busy === 0, "idle at cell 0")
        spin(7);
        spin(3);
        spin(3);
        `CHECK(motor_steps - before == 400, "same cell = exactly 2 revs")
        spin(0);

        // 스핀 중 리셋: 즉시 정지, 위치는 기억
        @(negedge clk); target = 8; start = 1;
        @(negedge clk); start = 0;
        wait_cycles(1000);
        rst = 1; wait_cycles(5); before = motor_steps; wait_cycles(500);
        `CHECK(motor_steps == before && busy === 0, "reset stops motor")
        `CHECK(motor_pos != 0, "was mid-spin")
        rst = 0; wait_cycles(100);
        spin(5);

        @(negedge clk); target = 3; start48 = 1;
        @(negedge clk); start48 = 0;
        wait (done48 === 1'b1); wait_cycles(5);
        `CHECK(n48 == 2 * 48 + 14, "rounded cell table (3*48/10 -> 14)")
        finish_tb("tb_stepper");
    end
endmodule
