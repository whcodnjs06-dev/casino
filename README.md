# 미니 카지노: FPGA 룰렛 베팅 게임

HBE-Combo II-DLD (xc7s75fgga484-1), Vivado 2020.1. 설계는 [docs/design.md](docs/design.md).

## 보드에 올리기

바로 올려 볼 파일: `mini_casino.bit` (클럭 1MHz, 스텝모터 200스텝 기준)

1. 보드의 클럭 선택 스위치를 **1MHz**에 맞춘다.
2. 전원을 켜기 전에 룰렛 **0번 칸**을 기준선에 맞춘다. 비트스트림을 다시 올릴 때도 다시 맞춘다.
3. Vivado Hardware Manager로 `mini_casino.bit`를 올린다.

코드를 고친 뒤 다시 만들 때 (PowerShell, 이 폴더에서):

```powershell
powershell -ExecutionPolicy Bypass -File scripts\build.ps1 -Bit
```

결과는 `%USERPROFILE%\vivado_work\mini_casino\`에 생긴다. 한글 경로를 피하려고 복사해서 빌드하므로,
**코드는 항상 이 폴더에서 고친다.** `-Bit`를 빼면 Vivado 프로젝트(.xpr)만 만든다.

## 시뮬레이션

```powershell
powershell -ExecutionPolicy Bypass -File scripts\sim.ps1
```

하나만 돌릴 때는 뒤에 이름을 붙인다 (예: `tb_fsm`).

| 테스트벤치 | 확인 내용 |
|---|---|
| `tb_input` | 채터링 제거, 한 번 누름 = 펄스 1개, 키 코드 |
| `tb_alu` | LFSR 범위, BCD 변환 전 범위, 판정·정산 |
| `tb_fsm` | 상태 전이, 금액 입력 예외, 게임 종료, 리셋 |
| `tb_display` | 7-segment, LCD 문구와 전송 순서 |
| `tb_stepper` | 당첨 칸 정지, 감속, 스핀 중 리셋 |
| `tb_piezo` | 효과음 |
| `tb_effects` | Full color LED, 서보, 연승 LED |
| `tb_top` | 스위치·키패드 조작부터 게임 종료까지 |

## 알려진 문제: 당첨 숫자가 고르지 않다

제안서대로 4비트 LFSR에서 (값−1)이 10 이상이면 다음 클럭 값을 쓴다. 버려지는 5개 값의 몫이 그 뒤에 오는
숫자에 몰려서, 15번 중 **7은 4번, 6과 9는 2번, 나머지는 1번** 나온다. 홀수는 60%, 짝수는 40%이다.
`tb_alu`는 유효한 값만 세므로 이 치우침을 잡지 않는다.

## 조작

| 입력 | 동작 |
|---|---|
| DIP1 | 올리면 리셋(처음 화면) |
| DIP2 | 올리면 시작. 리셋 후에는 내렸다가 다시 올린다 |
| 베팅 선택 | `0`~`9` 숫자, `*` 홀, `#` 짝 |
| 금액 입력 | 숫자(최대 3자리), `#` 확정, `*` 지우기 |

## 파일

| 파일 | 역할 |
|---|---|
| `rtl/top.v` | 전체 연결 |
| `rtl/game_fsm.v` | 게임 진행, 레지스터 |
| `rtl/debounce.v`, `keypad_enc.v` | 입력 |
| `rtl/lfsr4.v`, `bet_alu.v`, `bin2bcd.v` | 난수, 판정·정산, 10진 변환 |
| `rtl/seg7_display.v`, `lcd_text.v`, `lcd_ctrl.v` | 표시 |
| `rtl/stepper.v`, `piezo_sfx.v`, `rgb_led.v`, `servo_flag.v`, `streak_led.v` | 연출 |
| `constr/top.xdc` | 핀 배치 |

## 보드에서 확인할 것

시뮬레이션으로는 알 수 없는 값들이다. 다르면 아래처럼 고친다.

| 확인 | 다를 때 |
|---|---|
| 키패드 배열이 1~9, `*`, 0, `#` 순서인가 (KEY10=`*`, KEY11=0, KEY12=`#`) | `constr/top.xdc`의 key 핀 교환 |
| 7-segment 숫자가 정상인가 | 반전되어 보이면 `top.v`의 `SEG_ACTIVE_HIGH`를 0으로 |
| 잔액이 오른쪽 4자리에 바른 순서로 나오는가 | `seg7_display.v`의 `seg_com` 줄 수정 |
| 스텝모터가 도는가 | 떨기만 하면 `stepper.v`의 `BASE`를 키운다 (`CLK_HZ / 150`) |
| 한 바퀴 스텝 수가 200인가 (2바퀴+α 대신 다른 만큼 돌면 다름) | `top.v`의 `STEPS_PER_REV` |
| 서보 깃발 각도 | `servo_flag.v`의 `DOWN`, `UP` |
| LCD 글자가 나오는가 | 보드의 LCD 밝기 조절을 먼저 확인 |

**룰렛 판 숫자 방향:** 먼저 판 없이 돌려 회전 방향을 확인한다. 바늘은 고정이고 판이 돌기 때문에,
숫자 0→9는 **회전 반대 방향** 순서로 36° 간격에 써야 바늘이 당첨 숫자를 가리킨다.

스텝모터는 정지 중에도 위치 유지를 위해 전류가 흐른다. 오래 켜 두면 따뜻해질 수 있다.
