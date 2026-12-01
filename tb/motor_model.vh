// 스텝모터 모델: 코일 패턴의 변화를 따라가며 회전 위치를 센다 (motor, MOTOR_STEPS 필요)
integer motor_pos = 0;      // 0 ~ MOTOR_STEPS-1
integer motor_steps = 0;    // 누적 스텝 수
integer motor_phase = 0;
integer motor_next;

function integer phase_of;
    input [3:0] p;
    case (p)
        4'b0011: phase_of = 0;
        4'b0110: phase_of = 1;
        4'b1100: phase_of = 2;
        4'b1001: phase_of = 3;
        default: phase_of = -1;
    endcase
endfunction

always @(negedge clk) begin
    motor_next = phase_of(motor);
    if (motor_next < 0) begin
        errors = errors + 1; $display("FAIL bad coil pattern %b", motor);
    end else if (motor_next != motor_phase) begin
        if (motor_next != (motor_phase + 1) % 4) begin errors = errors + 1; $display("FAIL skipped step"); end
        motor_phase = motor_next;
        motor_pos = (motor_pos + 1) % MOTOR_STEPS;
        motor_steps = motor_steps + 1;
    end
end
