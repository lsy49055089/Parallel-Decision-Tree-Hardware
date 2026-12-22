`timescale 1ns/1ps
// New implementation, not a byte-for-byte recovery of the historical source.
// Four clocks per traversal round: LOAD, COMPARE, DECISION, COMMIT.
// COMMIT uses state code 100 for both intermediate and terminal rounds; done
// pulses only when a valid class is committed. SIX_STATE adds idle/advance
// scheduling without changing the traversal datapath.
module v3_parallel #(parameter PAPER_TREE=0, SIX_STATE=0)(
    input wire clock,reset,start,multi_mode,
    input wire [5:0] vector_id,first_vec_id,last_vec_id,
    output reg done,batch_done,error,busy,
    output reg [5:0] cur_vec_id,
    output reg [1:0] result_class,
    output reg [2:0] state_dbg,
    output reg [4:0] current_node_dbg,
    output reg vector_start_dbg,round_commit_dbg,
    output reg [4:0] round_node_dbg,
    output reg [1:0] step_mode_dbg,
    output reg [2:0] case_id_dbg,
    output reg [4:0] leaf_node_dbg
);
    localparam S_IDLE=3'b000,S_LOAD=3'b001,S_COMPARE=3'b010,
               S_DECISION=3'b011,S_COMMIT=3'b100,S_ADVANCE=3'b101;
    reg [5:0] last_q;
    reg multi_q;
    wire [31:0] x_mem;
    wire [4:0] adL,adR,leftL,leftR,rightL,rightR;
    v3_i_memory #(.PAPER_TREE(PAPER_TREE)) I_Memory(cur_vec_id,x_mem);
    v3_ad_memory #(.PAPER_TREE(PAPER_TREE)) AD_Memory(current_node_dbg,adL,adR,leftL,leftR,rightL,rightR);

    // LOAD captures input, three node IDs and their child addresses together.
    reg [31:0] x_q;
    reg [4:0] p_q,l_q,r_q,pl_q,pr_q,ll_q,lr_q,rl_q,rr_q;
    wire d1,d2,d3,v1,v2,v3;
    wire [1:0] c1,c2,c3,cl1,cr1;
    wire [4:0] n1,n2,n3;
    v3_un #(.PAPER_TREE(PAPER_TREE)) UN1(.attr_bus(x_q),.node(p_q),.adL(pl_q),.adR(pr_q),
        .direction(d1),.valid(v1),.class_out(c1),.next_node(n1),.CL(cl1),.CR(cr1),.score());
    v3_un #(.PAPER_TREE(PAPER_TREE)) UN2(.attr_bus(x_q),.node(l_q),.adL(ll_q),.adR(lr_q),
        .direction(d2),.valid(v2),.class_out(c2),.next_node(n2),.CL(),.CR(),.score());
    v3_un #(.PAPER_TREE(PAPER_TREE)) UN3(.attr_bus(x_q),.node(r_q),.adL(rl_q),.adR(rr_q),
        .direction(d3),.valid(v3),.class_out(c3),.next_node(n3),.CL(),.CR(),.score());

    // COMPARE: one result epoch across all three UNs (C-shadow CL/CR included).
    reg d1_q,d2_q,d3_q,v1_q,v2_q,v3_q;
    reg [1:0] cl_q,cr_q,c2_q,c3_q;
    reg [4:0] n1_q,n2_q,n3_q;
    wire sel_valid,sel_leaf;
    wire [1:0] sel_class,sel_step;
    wire [4:0] sel_next;
    wire [2:0] sel_case;
    v3_selection Logic(v1_q,d1_q,cl_q,cr_q,n1_q,l_q,r_q,
        v2_q,v3_q,c2_q,c3_q,n2_q,n3_q,
        sel_valid,sel_leaf,sel_class,sel_step,sel_next,sel_case);
    // DECISION: register selection before committing result/address.
    reg sel_valid_q,sel_leaf_q;
    reg [1:0] sel_class_q,sel_step_q;
    reg [4:0] sel_next_q;
    reg [2:0] sel_case_q;
    reg [4:0] sel_leaf_addr_q;

    task accept_request;
        begin
            if((multi_mode && (first_vec_id>last_vec_id || last_vec_id>6'd36)) ||
               (!multi_mode && vector_id>6'd36)) begin
                error<=1'b1; busy<=1'b0; result_class<=2'd3;
            end else begin
                multi_q<=multi_mode;
                cur_vec_id<=multi_mode ? first_vec_id : vector_id;
                last_q<=multi_mode ? last_vec_id : vector_id;
                current_node_dbg<=5'd0;
                result_class<=2'd3; leaf_node_dbg<=31; busy<=1'b1; error<=1'b0;
                vector_start_dbg<=1'b1;
                state_dbg<=S_LOAD;
            end
        end
    endtask
    task advance_batch;
        begin
            if(multi_q && cur_vec_id<last_q) begin
                cur_vec_id<=cur_vec_id+1'b1; current_node_dbg<=5'd0;
                result_class<=2'd3; leaf_node_dbg<=31; vector_start_dbg<=1'b1; state_dbg<=S_LOAD;
            end else begin
                busy<=1'b0; state_dbg<=SIX_STATE ? S_IDLE : S_LOAD;
            end
        end
    endtask

    always @(posedge clock) begin
        if(reset) begin
            done<=0; batch_done<=0; error<=0; busy<=0;
            cur_vec_id<=0; last_q<=0; multi_q<=0; result_class<=2'd3;
            state_dbg<=SIX_STATE ? S_IDLE : S_LOAD; current_node_dbg<=0;
            vector_start_dbg<=0; round_commit_dbg<=0; round_node_dbg<=0;
            step_mode_dbg<=0; case_id_dbg<=0; leaf_node_dbg<=31;
            x_q<=0; p_q<=31; l_q<=31; r_q<=31;
            pl_q<=31; pr_q<=31; ll_q<=31; lr_q<=31; rl_q<=31; rr_q<=31;
            d1_q<=0; d2_q<=0; d3_q<=0; v1_q<=0; v2_q<=0; v3_q<=0;
            cl_q<=3; cr_q<=3; c2_q<=3; c3_q<=3;
            n1_q<=31; n2_q<=31; n3_q<=31;
            sel_valid_q<=0; sel_leaf_q<=0; sel_class_q<=3;
            sel_next_q<=31; sel_step_q<=0; sel_case_q<=0; sel_leaf_addr_q<=31;
        end else begin
            done<=0; batch_done<=0; vector_start_dbg<=0; round_commit_dbg<=0;
            case(state_dbg)
                S_IDLE: if(start) accept_request;
                S_LOAD: begin
                    if(!busy) begin if(start) accept_request; end
                    else begin
                        x_q<=x_mem; p_q<=current_node_dbg; l_q<=adL; r_q<=adR;
                        pl_q<=adL; pr_q<=adR; ll_q<=leftL; lr_q<=leftR; rl_q<=rightL; rr_q<=rightR;
                        state_dbg<=S_COMPARE;
                    end
                end
                S_COMPARE: begin
                    d1_q<=d1; d2_q<=d2; d3_q<=d3; v1_q<=v1; v2_q<=v2; v3_q<=v3;
                    cl_q<=cl1; cr_q<=cr1; c2_q<=c2; c3_q<=c3;
                    n1_q<=n1; n2_q<=n2; n3_q<=n3;
                    state_dbg<=S_DECISION;
                end
                S_DECISION: begin
                    sel_valid_q<=sel_valid; sel_leaf_q<=sel_leaf; sel_class_q<=sel_class;
                    sel_next_q<=sel_next; sel_step_q<=sel_step; sel_case_q<=sel_case;
                    // Independent leaf-ID trace for verification, not functional selection.
                    sel_leaf_addr_q<=sel_leaf ? (sel_step==1 ? (d1_q ? pr_q : pl_q) :
                        (d1_q ? (d3_q ? rr_q : rl_q) : (d2_q ? lr_q : ll_q))) : 5'd31;
                    state_dbg<=S_COMMIT;
                end
                S_COMMIT: begin
                    if(done) begin
                        if(SIX_STATE) state_dbg<=S_ADVANCE;
                        else advance_batch;
                    end else if(sel_valid_q) begin
                        round_commit_dbg<=1'b1; round_node_dbg<=p_q;
                        step_mode_dbg<=sel_step_q; case_id_dbg<=sel_case_q;
                        if(sel_leaf_q && sel_class_q!=2'd3) begin
                            result_class<=sel_class_q; leaf_node_dbg<=sel_leaf_addr_q; done<=1'b1;
                            batch_done<=multi_q && cur_vec_id==last_q;
                        end else if(!sel_leaf_q && sel_next_q!=5'd31 && sel_next_q!=p_q) begin
                            current_node_dbg<=sel_next_q; state_dbg<=S_LOAD;
                        end else begin
                            error<=1'b1; busy<=1'b0; state_dbg<=SIX_STATE ? S_IDLE : S_LOAD;
                        end
                    end else begin
                        error<=1'b1; busy<=1'b0; state_dbg<=SIX_STATE ? S_IDLE : S_LOAD;
                    end
                end
                S_ADVANCE: advance_batch;
                default: begin error<=1'b1; busy<=1'b0; state_dbg<=SIX_STATE ? S_IDLE : S_LOAD; end
            endcase
        end
    end
endmodule
