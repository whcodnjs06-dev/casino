// 피에조 효과음
module tb_piezo;
    `include "tb_util.vh"

    reg rst = 0, ev_nomoney = 0, ev_win = 0, ev_lose = 0, ev_gameover = 0, ev_jackpot = 0, click = 0;
    wire piezo;
    piezo_sfx #(.CLK_HZ(100_000)) dut (
        .clk(clk), .rst(rst), .ev_nomoney(ev_nomoney), .ev_win(ev_win), .ev_lose(ev_lose),
        .ev_gameover(ev_gameover), .ev_jackpot(ev_jackpot), .click(click), .piezo(piezo));

    integer cyc = 0, toggles = 0, last_toggle = 0, first_half = 0, final_half = 0, g;
    reg prev = 0;
    always @(negedge clk) begin
        cyc = cyc + 1;
        if (piezo !== prev) begin
            g = cyc - last_toggle;
            toggles = toggles + 1;
            if (toggles == 2) first_half = g;
            if (toggles >= 2 && g < 1000) final_half = g;
            last_toggle = cyc;
            prev = piezo;
        end
    end

    task clear;
        begin toggles = 0; first_half = 0; final_half = 0; end
    endtask

    task play;
        input [5:0] ev;
        begin
            clear;
            @(negedge clk); {click, ev_jackpot, ev_gameover, ev_lose, ev_win, ev_nomoney} = ev;
            @(negedge clk); {click, ev_jackpot, ev_gameover, ev_lose, ev_win, ev_nomoney} = 6'b0;
        end
    endtask

    task silent_now;
        begin
            clear; wait_cycles(3000);
            `CHECK(toggles == 0 && piezo === 0, "silent")
        end
    endtask

    initial begin
        wait_cycles(5);   // 시각 0의 초기값 적용 이후부터 측정
        silent_now;
        play(6'b000010); wait_cycles(110_000);        // 승리: 상승음 C5 → C6
        `CHECK(first_half >= 94 && first_half <= 97, "win starts at C5")
        `CHECK(final_half >= 46 && final_half <= 49, "win ends at C6")
        silent_now;
        play(6'b000100); wait_cycles(110_000);        // 패배: 하강음
        `CHECK(final_half > first_half && first_half > 0, "lose goes down")
        silent_now;
        play(6'b000001); wait_cycles(90_000);         // 경고음은 1초 안에 끝남
        `CHECK(toggles > 20 && first_half >= 220, "low warning tone")
        wait_cycles(10_000); silent_now;
        play(6'b001000); wait_cycles(200_000);
        `CHECK(toggles > 50 && final_half > first_half, "game over")
        silent_now;
        play(6'b010000); wait_cycles(250_000);
        `CHECK(toggles > 200, "jackpot melody")
        silent_now;
        play(6'b100000); wait_cycles(2_000);          // 클릭: 짧게 끝남
        `CHECK(toggles >= 10 && toggles <= 30, "click burst")
        silent_now;
        play(6'b010000); wait_cycles(5_000);
        rst = 1; wait_cycles(3); silent_now; rst = 0; silent_now;
        finish_tb("tb_piezo");
    end
endmodule
