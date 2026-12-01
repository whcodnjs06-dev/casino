// 테스트벤치 공통: errors 카운터, CHECK, 종료 보고
integer errors = 0;
reg clk = 1'b0;
always #5 clk = ~clk;

`define CHECK(cond, msg) \
    if ((cond) !== 1'b1) begin errors = errors + 1; $display("FAIL %0s (t=%0t)", msg, $time); end

task finish_tb;
    input [8*24-1:0] name;
    begin
        if (errors == 0) $display("PASS %0s", name);
        else $display("FAIL %0s: %0d errors", name, errors);
        $finish;
    end
endtask

task wait_cycles;
    input integer n;
    integer k;
    begin
        for (k = 0; k < n; k = k + 1) @(negedge clk);
    end
endtask
