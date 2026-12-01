// 4비트 LFSR (x^4 + x^3 + 1). 1~15를 반복하며 매 클럭 돈다.
// 당첨 숫자 = 값 - 1, 10 이상이면 valid = 0 (다음 클럭 값으로 다시 뽑는다)
module lfsr4(
    input  wire       clk,
    output wire [3:0] num,
    output wire       valid
);
    reg [3:0] q = 4'b0001;

    always @(posedge clk)
        q <= {q[2:0], q[3] ^ q[2]};

    assign num   = q - 4'd1;
    assign valid = (num < 4'd10);
endmodule
