// 상태, 베팅 종류, 키 코드 (모듈 안에서 `include)
localparam [3:0] ST_IDLE       = 4'd0,
                 ST_BET_SELECT = 4'd1,
                 ST_BET_AMOUNT = 4'd2,
                 ST_NO_MONEY   = 4'd3,
                 ST_DRAW       = 4'd4,   // 유효한 난수가 나올 때까지 대기
                 ST_SPIN       = 4'd5,
                 ST_JUDGE      = 4'd6,
                 ST_SETTLE     = 4'd7,
                 ST_RESULT     = 4'd8,   // 승패 연출
                 ST_CHECK      = 4'd9,
                 ST_GAME_OVER  = 4'd10,
                 ST_JACKPOT    = 4'd11;

localparam [1:0] BT_NUM = 2'd0, BT_ODD = 2'd1, BT_EVEN = 2'd2;

// 0~9는 숫자 키
localparam [3:0] KEY_STAR = 4'd10, KEY_HASH = 4'd11;
