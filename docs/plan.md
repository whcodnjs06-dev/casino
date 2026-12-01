# 미니 카지노 구현 계획

**Goal:** 제안서의 게임을 Verilog로 구현하고 시뮬레이션·비트스트림 생성까지 확인한다.
**Architecture:** 단일 클럭, enable tick, `game_fsm`이 입력 펄스를 받아 연산·출력 모듈을 제어.
**Tech Stack:** Verilog-2001, Vivado 2020.1 (xsim).
**Spec:** `design.md`
**실행:** 현재 세션에서 직접 (git 저장소가 아니므로 커밋 없음).

## Global Constraints
- 파라미터 `CLK_HZ`(기본 1_000_000); 테스트벤치는 20_000.
- 상태 코드는 `rtl/casino_defs.vh`. 키 코드: 0~9 숫자, 10 `*`, 11 `#`.
- LCD 문구는 16자 이내 영어.
- 각 테스트벤치는 성공 시 `PASS <이름>`, 실패 시 `FAIL ...` 출력. 실행: `scripts/sim.ps1` (한글 경로를 피해 `%TEMP%`에서 실행).

## Review Focus
- 스핀 중 리셋 → 다음 스핀이 정확한 칸에 멈춤 (`tb_stepper`)
- 0칩 확정, 4번째 자리 입력 → 무시 (`tb_fsm`)
- 잔액과 같은 금액은 허용, 1 큰 금액은 NO_MONEY (`tb_fsm`)
- 스핀·결과·종료 상태의 키 입력 무시 (`tb_fsm`)
- DIP2를 올린 채 리셋 해제 → 다시 올리기 전까지 IDLE (`tb_top`)

## Tasks
각 작업: 테스트벤치 작성 → 실패 확인 → 구현 → PASS 확인.

- [ ] 1. 입력: `debounce(clk, din) -> level, rise` / `keypad_enc(rise[11:0]) -> valid, code[3:0]`
- [ ] 2. 연산: `lfsr4(clk) -> num[3:0], valid` / `bin2bcd(bin[12:0]) -> bcd[15:0]` / `bet_alu(balance, bet, bet_type, bet_num, win_num) -> win, enough, next_balance`
- [ ] 3. FSM: `game_fsm` (잔액·금액·베팅·연승 레지스터, `spin_start`, `ev_*` 펄스)
- [ ] 4. 표시: `seg7_display(clk, bcd) -> seg_data, seg_com` / `lcd_text(...) -> line1, line2[127:0]` / `lcd_ctrl(clk, line1, line2) -> lcd_e, lcd_rs, lcd_rw, lcd_data`
- [ ] 5. 연출: `stepper(clk, rst, start, target) -> stepmotor, busy, done, click` / `piezo_sfx` / `rgb_led` / `servo_flag` / `streak_led`
- [ ] 6. 통합: `top`, `constr/top.xdc`, `tb_top`, `scripts/build.tcl`, README
- [ ] 7. 합성·구현·비트스트림, 타이밍/DRC 확인, 자체 검토
