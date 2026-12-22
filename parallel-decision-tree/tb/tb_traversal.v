`timescale 1ns/1ps
// Each fixture has an independent, explicit expected leaf/class/depth table.
// No expected output is read from the DUT's memories.
module dt_fixture_test #(parameter PAPER_TREE=0)(output reg finished);
    reg clock=0;
    always #5 clock=~clock;
    reg reset=1,start=0,multi_mode=0;
    reg [5:0] vec=0;
    wire d4,d6,ds,b4,b6,e4,e6,es,busy4,busy6,busys;
    wire [5:0] cur4,cur6;
    wire [1:0] c4,c6,cs,step4,step6;
    wire [2:0] state4,state6,case4,case6;
    wire [4:0] node4,node6,nodes,round4,round6,leaf4,leaf6,leafs;
    wire launch4,launch6,launchs,commit4,commit6,commits;
    parallel_un3 #(.PAPER_TREE(PAPER_TREE),.SIX_STATE(0)) P4(clock,reset,start,multi_mode,vec,6'd0,6'd36,
        d4,b4,e4,busy4,cur4,c4,state4,node4,launch4,commit4,round4,step4,case4,leaf4);
    parallel_un3 #(.PAPER_TREE(PAPER_TREE),.SIX_STATE(1)) P6(clock,reset,start,multi_mode,vec,6'd0,6'd36,
        d6,b6,e6,busy6,cur6,c6,state6,node6,launch6,commit6,round6,step6,case6,leaf6);
    single_un #(.PAPER_TREE(PAPER_TREE)) S(clock,reset,start && !multi_mode,vec,busys,ds,es,cs,nodes,launchs,commits,leafs);
    integer cycles=0;
    always @(posedge clock) cycles=cycles+1;
    function integer exp_leaf;
        input integer idx;
        begin
            case(idx%9)
                0: exp_leaf=4;
                1: exp_leaf=8;
                2: exp_leaf=PAPER_TREE?15:13;
                3: exp_leaf=PAPER_TREE?16:14;
                4: exp_leaf=PAPER_TREE?11:9;
                5: exp_leaf=PAPER_TREE?25:10;
                6: exp_leaf=PAPER_TREE?26:11;
                7: exp_leaf=PAPER_TREE?13:15;
                8: exp_leaf=PAPER_TREE?14:16;
                default: exp_leaf=-1;
            endcase
        end
    endfunction
    function [1:0] exp_class;
        input integer idx;
        begin
            case(idx%9)
                0: exp_class=0;
                1: exp_class=1;
                2: exp_class=PAPER_TREE?0:1;
                3: exp_class=2;
                4: exp_class=2;
                5: exp_class=PAPER_TREE?2:1;
                6: exp_class=PAPER_TREE?1:0;
                7: exp_class=PAPER_TREE?0:2;
                8: exp_class=PAPER_TREE?1:0;
                default: exp_class=3;
            endcase
        end
    endfunction
    function integer exp_depth;
        input integer idx;
        begin
            case(idx%9)
                0: exp_depth=2;
                1,4: exp_depth=3;
                2,3: exp_depth=4;
                5,6: exp_depth=PAPER_TREE?4:3;
                7,8: exp_depth=PAPER_TREE?3:4;
                default: exp_depth=-1;
            endcase
        end
    endfunction
    function integer exp_second;
        input integer idx;
        begin
            case(idx%9)
                1,2,3: exp_second=3;
                4,5: exp_second=5;
                6: exp_second=PAPER_TREE?5:6;
                7,8: exp_second=6;
                default: exp_second=-1;
            endcase
        end
    endfunction
    function integer exp_case;
        input integer node;
        begin
            case(node)
                0: exp_case=1;
                3: exp_case=2;
                5: exp_case=PAPER_TREE?3:4;
                6: exp_case=PAPER_TREE?4:3;
                default: exp_case=0;
            endcase
        end
    endfunction
    integer i,first_cycle,t4,t6,ts,n4,n6,ns,steps4,steps6,timeout,depth;
    integer batch4,batch6,bstart,bend4,bend6;
    reg [3:0] cases_seen=0;
    initial begin
        finished=0;
        repeat(3) @(negedge clock);
        reset=0;
        for(i=0;i<37;i=i+1) begin
            repeat(3) @(negedge clock);
            vec=i[5:0]; start=1;
            @(posedge clock); #1;
            if(!launch4||!launch6||!launchs) $fatal(1,"launch missing fixture=%0d vector=%0d",PAPER_TREE,i);
            first_cycle=cycles; t4=-1;t6=-1;ts=-1;n4=0;n6=0;ns=0;steps4=0;steps6=0;timeout=0;
            depth=exp_depth(i);
            @(negedge clock); start=0;
            while(t4<0 || t6<0 || ts<0) begin
                @(posedge clock); #1;
                timeout=timeout+1;
                if(timeout>40 || e4||e6||es) $fatal(1,"timeout/error fixture=%0d vec=%0d",PAPER_TREE,i);
                if(commits) ns=ns+1;
                if(commit4) begin
                    if(round4!==(n4==0 ? 5'd0 : exp_second(i)) ||
                       case4!==exp_case(round4)) $fatal(1,"4-state path or case mismatch vec=%0d round=%0d node=%0d case=%0d",i,n4,round4,case4);
                    if(cycles-first_cycle != (n4+1)*4) $fatal(1,"hidden clock in 4-state round");
                    n4=n4+1;steps4=steps4+step4;cases_seen[case4-1]=1;
                end
                if(commit6) begin
                    if(round6!==(n6==0 ? 5'd0 : exp_second(i)) || case6!==exp_case(round6))
                        $fatal(1,"6-state path or case mismatch");
                    n6=n6+1;steps6=steps6+step6;
                end
                if(d4) begin
                    if(t4>=0||c4!==exp_class(i)||leaf4!==exp_leaf(i)||state4!==3'd4) $fatal(1,"4-state Class/DONE failure");
                    t4=cycles-first_cycle;
                end
                if(d6) begin
                    if(t6>=0||c6!==exp_class(i)||leaf6!==exp_leaf(i)||state6!==3'd4) $fatal(1,"6-state Class/DONE failure");
                    t6=cycles-first_cycle;
                end
                if(ds) begin
                    if(ts>=0||cs!==exp_class(i)||leafs!==exp_leaf(i)) $fatal(1,"single Class/DONE failure");
                    ts=cycles-first_cycle;
                end
            end
            if(ns!=depth || n4!=(depth+1)/2 || n6!=n4 || steps4!=depth || steps6!=depth ||
                ts!=3*depth || t4!=4*((depth+1)/2) || t6!=t4)
                $fatal(1,"cycle/traversal mismatch fixture=%0d vec=%0d depth=%0d cycles S/P4/P6=%0d/%0d/%0d",PAPER_TREE,i,depth,ts,t4,t6);
            $display("fixture=%0d vec=%0d actual_leaf=%0d class=%0d depth=%0d single=%0d parallel4=%0d parallel6=%0d rounds=%0d",
                PAPER_TREE,i,leaf4,exp_class(i),depth,ts,t4,t6,n4);
        end
        if(cases_seen!==4'b1111) $fatal(1,"missing case coverage fixture=%0d mask=%b",PAPER_TREE,cases_seen);
        // Batch scheduling: test back-to-back vectors (no external reset).
        repeat(4) @(negedge clock);
        start=1;multi_mode=1;batch4=0;batch6=0;bend4=-1;bend6=-1;
        @(posedge clock); #1;
        if(!launch4||!launch6) $fatal(1,"batch request not accepted");
        bstart=cycles;
        @(negedge clock);start=0;
        while(bend4<0||bend6<0) begin
            @(posedge clock);#1;
            if(e4||e6||cycles-bstart>700) $fatal(1,"batch timeout/error");
            if(d4) begin
                if(cur4!==batch4[5:0]||c4!==exp_class(batch4)||leaf4!==exp_leaf(batch4)||state4!==3'd4) $fatal(1,"batch4 mismatch");
                batch4=batch4+1;
            end
            if(d6) begin
                if(cur6!==batch6[5:0]||c6!==exp_class(batch6)||leaf6!==exp_leaf(batch6)||state6!==3'd4) $fatal(1,"batch6 mismatch");
                batch6=batch6+1;
            end
            if(b4) begin if(!d4||batch4!=37) $fatal(1,"batch4 completion invalid"); bend4=cycles-bstart;end
            if(b6) begin if(!d6||batch6!=37) $fatal(1,"batch6 completion invalid"); bend6=cycles-bstart;end
        end
        if(bend4>=bend6) $fatal(1,"4-state batch scheduling failed to improve");
        $display("PASS fixture=%0d 37/37 single + 4-state + 6-state; all four cases; batch cycles 4-state=%0d 6-state=%0d",PAPER_TREE,bend4,bend6);
        // Invalid request must not be mistaken for successful classification.
        repeat(4) @(negedge clock);
        multi_mode=0; vec=6'd63; start=1;
        @(posedge clock); #1;
        if(!e4||!e6||!es||d4||d6||ds) $fatal(1,"invalid vector acceptance");
        @(negedge clock);start=0;
        reset=1; @(posedge clock); #1;
        if(e4||e6||es||busy4||busy6||busys||d4||d6||ds) $fatal(1,"reset failed");
        // Reset during an in-flight traversal and verify no stale completion.
        @(negedge clock); reset=0; vec=6'd2; start=1;
        @(posedge clock); #1;
        if(!launch4||!launch6||!launchs) $fatal(1,"recovery launch missing");
        @(negedge clock); start=0;
        @(posedge clock); #1;
        @(negedge clock); reset=1;
        @(posedge clock); #1;
        if(busy4||busy6||busys||d4||d6||ds) $fatal(1,"in-flight reset failed");
        @(negedge clock); reset=0;
        repeat(5) begin @(posedge clock); #1; if(d4||d6||ds) $fatal(1,"stale completion after reset"); end
        $display("PASS fixture=%0d invalid request and in-flight reset",PAPER_TREE);
        finished=1;
    end
endmodule

module tb_traversal;
    wire regression_done,paper_done;
    dt_fixture_test #(.PAPER_TREE(0)) regression(regression_done);
    dt_fixture_test #(.PAPER_TREE(1)) paper(paper_done);
    initial begin
        wait(regression_done && paper_done);
        $display("PASS traversal: both fixtures, 4 clocks per parallel round; 3 clocks per sequential node");
        $finish;
    end
    initial begin #40000; $fatal(1,"global timeout"); end
endmodule
