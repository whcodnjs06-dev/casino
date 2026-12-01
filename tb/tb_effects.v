// Full color LED, 서보 깃발, 연승 LED
module tb_effects;
    `include "tb_util.vh"
    `include "casino_defs.vh"

    reg [3:0] state = ST_IDLE, streak = 0;
    reg win = 0;
    wire [3:0] r, g, b;
    wire servo;
    wire [7:0] led;
    // CLK_HZ=100_000: 서보 주기 2000, 내림 70, 올림 150
    rgb_led    #(.CLK_HZ(100_000)) u_rgb (.clk(clk), .state(state), .win(win), .fled_r(r), .fled_g(g), .fled_b(b));
    servo_flag #(.CLK_HZ(100_000)) u_srv (.clk(clk), .state(state), .win(win), .servo(servo));
    streak_led #(.CLK_HZ(100_000)) u_led (.clk(clk), .state(state), .streak(streak), .led(led));

    integer cyc = 0, rise_at = 0, width = 0, period = 0, n_up = 0, n_down = 0;
    reg prev = 0;
    always @(negedge clk) begin
        cyc = cyc + 1;
        if (servo && !prev) begin period = cyc - rise_at; rise_at = cyc; end
        if (!servo && prev) begin
            width = cyc - rise_at;
            if (width == 150) n_up = n_up + 1;
            if (width == 70) n_down = n_down + 1;
        end
        prev = servo;
    end

    integer i, changes, lit, dark;
    reg [11:0] last_rgb;
    reg [7:0] last_led;

    initial begin
        wait_cycles(6000);
        `CHECK({r, g, b} === 12'h000 && led === 8'h00, "idle off")
        `CHECK(width == 70 && period == 2000, "flag down")

        state = ST_RESULT; win = 1; streak = 3; wait_cycles(6000);
        `CHECK(g === 4'hF && r === 0 && b === 0, "win green")
        `CHECK(width == 150 && period == 2000, "flag up on win")
        `CHECK(led === 8'b0000_0111, "streak 3")
        win = 0; streak = 0; wait_cycles(6000);
        `CHECK(r === 4'hF && g === 0 && b === 0, "lose red")
        `CHECK(width == 70, "flag down on lose")
        state = ST_BET_SELECT; streak = 8; wait_cycles(5);
        `CHECK(led === 8'hFF && {r, g, b} === 12'h000, "streak 8")

        state = ST_GAME_OVER; lit = 0; dark = 0;
        for (i = 0; i < 200_000; i = i + 1) begin
            @(negedge clk);
            if (r === 4'hF) lit = lit + 1;
            if (r === 4'h0) dark = dark + 1;
            if (g !== 0 || b !== 0) errors = errors + 1;
        end
        `CHECK(lit > 50_000 && dark > 50_000, "game over blinks red")

        state = ST_JACKPOT; changes = 0; n_up = 0; n_down = 0; last_rgb = {r, g, b}; last_led = led;
        lit = 0;
        for (i = 0; i < 300_000; i = i + 1) begin
            @(negedge clk);
            if ({r, g, b} !== last_rgb) begin changes = changes + 1; last_rgb = {r, g, b}; end
            if (led !== last_led) begin lit = lit + 1; last_led = led; end
        end
        `CHECK(changes >= 8, "rainbow cycles")
        `CHECK(n_up > 10 && n_down > 10, "flag waves")
        `CHECK(lit >= 8, "led chase")
        finish_tb("tb_effects");
    end
endmodule
