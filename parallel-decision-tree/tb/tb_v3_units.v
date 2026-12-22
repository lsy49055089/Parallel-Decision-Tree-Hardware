`timescale 1ns/1ps
module tb_v3_units;
    reg [31:0] x,w;
    reg signed [9:0] thold;
    wire signed [10:0] score;
    wire direction;
    v3_m2 arithmetic(x,w,thold,score,direction);
    reg [7:0] a,b;
    wire [7:0] q;
    v3_qmult mult(a,b,q);
    reg pv,pd,lv,rv;
    reg [1:0] cl,cr,lc,rc;
    reg [4:0] pn,ln,rn,l_next,r_next;
    wire valid,leaf;
    wire [1:0] cls,step;
    wire [4:0] nxt;
    wire [2:0] ci;
    v3_selection sel(pv,pd,cl,cr,pn,ln,rn,lv,rv,lc,rc,l_next,r_next,valid,leaf,cls,step,nxt,ci);
    initial begin
        x={8'hfd,8'h03,8'hff,8'h01};w={4{8'd8}};thold=10'sd2;
        a=127;b=127; #1;
        if(score!==11'sd0||direction!==1'b1||q!==8'hf0)
            $fatal(1,"Q4.4 boundary/overflow mismatch score=%0d direction=%b q=%h",score,direction,q);
        thold=10'sd1;#1;
        if(score!==-11'sd1||direction!==1'b0) $fatal(1,"threshold sign mismatch");
        // NN: left branch is valid Class after UN2 operation; ignore UN3 Class.
        pv=1;pd=0;lv=1;rv=1;cl=3;cr=3;lc=0;rc=2;ln=1;rn=2;pn=1;l_next=31;r_next=31;#1;
        if(!valid||!leaf||cls!==0||step!==2||ci!==1||nxt!==31) $fatal(1,"grandchild leaf select");
        // Unselected class must not end traversal.
        lc=3;l_next=7;#1;
        if(!valid||leaf||cls!==3||step!==2||nxt!==7) $fatal(1,"ignore speculative sibling");
        // Direct leaf overrides candidate output.
        pd=1;cr=1;pn=31;#1;
        if(!valid||!leaf||cls!==1||step!==1||ci!==2||nxt!==31) $fatal(1,"direct leaf override");
        // No valid class or address: not a successful leaf.
        cr=3;pn=2;rc=3;r_next=31;#1;
        if(valid||leaf||cls!==3||nxt!==31) $fatal(1,"invalid result masqueraded as leaf");
        // Address/epoch mismatch.
        r_next=12;pn=1;#1;
        if(valid||leaf) $fatal(1,"wrong candidate address accepted");
        // Invalid parent must block even if child class is valid.
        pv=0;pn=2;rc=2;#1;
        if(valid||leaf) $fatal(1,"invalid parent accepted");
        $display("PASS V3 units: Q4.4 sign/wrap, direct leaf, grandchild leaf, speculative exclusion, invalid address");
        $finish;
    end
endmodule
