`timescale 1ns/1ps
// Q4.4 signed 8-bit inputs; reconstructed arithmetic contract:
// full signed 16-bit product, arithmetic shift by 4, retain low 8 bits.
// Negative fractions round toward -infinity; overflow wraps. The precise
// original qmult rounding/overflow behavior has not been recovered.
module v3_qmult(
    input wire signed [7:0] a,b,
    output wire signed [7:0] q
);
    wire signed [15:0] raw = a*b;
    wire signed [15:0] scaled = raw >>> 4;
    assign q=scaled[7:0];
endmodule

module v3_m2(
    input wire [31:0] x,w,
    input wire signed [9:0] thold,
    output wire signed [10:0] score,
    output wire direction
);
    wire signed [7:0] p0,p1,p2,p3;
    v3_qmult m0(x[7:0],w[7:0],p0);
    v3_qmult m1(x[15:8],w[15:8],p1);
    v3_qmult m2(x[23:16],w[23:16],p2);
    v3_qmult m3(x[31:24],w[31:24],p3);
    // Width grows at each balanced adder level; explicitly sign extend.
    wire signed [8:0] s01=$signed({p0[7],p0})+$signed({p1[7],p1});
    wire signed [8:0] s23=$signed({p2[7],p2})+$signed({p3[7],p3});
    wire signed [9:0] sum=$signed({s01[8],s01})+$signed({s23[8],s23});
    assign score=$signed({sum[9],sum})+$signed({thold[9],thold});
    // Historical Decision convention: n = sign(sum + thold), dir = ~n.
    assign direction=~score[10];
endmodule
