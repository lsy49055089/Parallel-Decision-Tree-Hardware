`timescale 1ns/1ps
// Fair sequential reference using the same fixture and UN datapath.
// Three clocks per internal node: LOAD -> COMPARE -> COMMIT.
module v3_single #(parameter PAPER_TREE=0)(
    input wire clock,reset,start,
    input wire [5:0] vector_id,
    output reg busy,done,error,
    output reg [1:0] result_class,
    output reg [4:0] current_node,
    output reg vector_start_dbg,round_commit_dbg,
    output reg [4:0] leaf_node_dbg
);
    localparam IDLE=2'd0,LOAD=2'd1,COMPARE=2'd2,COMMIT=2'd3;
    reg [1:0] state;
    reg [5:0] vec_q;
    wire [31:0] x_mem;
    wire [4:0] adL,adR;
    v3_i_memory #(.PAPER_TREE(PAPER_TREE)) I_Memory(vec_q,x_mem);
    v3_ad_memory #(.PAPER_TREE(PAPER_TREE)) AD_Memory(.node(current_node),.adL(adL),.adR(adR),.leftL(),.leftR(),.rightL(),.rightR());
    reg [31:0] x_q;
    reg [4:0] node_q,adL_q,adR_q;
    wire valid,direction;
    wire [1:0] cls;
    wire [4:0] nxt;
    v3_un #(.PAPER_TREE(PAPER_TREE)) UN1(.attr_bus(x_q),.node(node_q),.adL(adL_q),.adR(adR_q),
        .valid(valid),.class_out(cls),.next_node(nxt),.direction(direction),.CL(),.CR(),.score());
    reg valid_q;
    reg [1:0] cls_q;
    reg [4:0] nxt_q,selected_ad_q;
    always @(posedge clock) begin
        if(reset) begin
            state<=IDLE; busy<=0; done<=0; error<=0; result_class<=3; current_node<=0;
            vec_q<=0; x_q<=0; node_q<=31; adL_q<=31; adR_q<=31;
            valid_q<=0; cls_q<=3; nxt_q<=31; selected_ad_q<=31; leaf_node_dbg<=31; vector_start_dbg<=0; round_commit_dbg<=0;
        end else begin
            done<=0; vector_start_dbg<=0; round_commit_dbg<=0;
            case(state)
                IDLE: if(start) begin
                    if(vector_id>6'd36) begin error<=1; result_class<=3; end
                    else begin vec_q<=vector_id; current_node<=0; busy<=1; error<=0;
                        result_class<=3; leaf_node_dbg<=31; vector_start_dbg<=1; state<=LOAD; end
                end
                LOAD: begin x_q<=x_mem; node_q<=current_node; adL_q<=adL; adR_q<=adR; state<=COMPARE; end
                COMPARE: begin valid_q<=valid; cls_q<=cls; nxt_q<=nxt; selected_ad_q<=direction ? adR_q : adL_q; state<=COMMIT; end
                COMMIT: begin
                    if(valid_q) begin
                        round_commit_dbg<=1;
                        if(cls_q!=3) begin result_class<=cls_q; leaf_node_dbg<=selected_ad_q; busy<=0; done<=1; state<=IDLE; end
                        else if(nxt_q!=31 && nxt_q!=current_node) begin current_node<=nxt_q; state<=LOAD; end
                        else begin error<=1; busy<=0; state<=IDLE; end
                    end else begin error<=1; busy<=0; state<=IDLE; end
                end
                default: begin error<=1; busy<=0; state<=IDLE; end
            endcase
        end
    end
endmodule
