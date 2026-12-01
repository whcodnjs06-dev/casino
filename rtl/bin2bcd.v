// 이진수(13비트, 0~8191) → BCD 4자리. shift-and-add-3 조합회로
module bin2bcd(
    input  wire [12:0] bin,
    output reg  [15:0] bcd
);
    integer i;

    always @(*) begin
        bcd = 16'd0;
        for (i = 12; i >= 0; i = i - 1) begin
            if (bcd[3:0]   >= 4'd5) bcd[3:0]   = bcd[3:0]   + 4'd3;
            if (bcd[7:4]   >= 4'd5) bcd[7:4]   = bcd[7:4]   + 4'd3;
            if (bcd[11:8]  >= 4'd5) bcd[11:8]  = bcd[11:8]  + 4'd3;
            if (bcd[15:12] >= 4'd5) bcd[15:12] = bcd[15:12] + 4'd3;
            bcd = {bcd[14:0], bin[i]};
        end
    end
endmodule
