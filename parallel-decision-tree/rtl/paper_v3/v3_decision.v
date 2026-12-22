`timescale 1ns/1ps
module v3_decision(
    input wire internal_valid,direction,
    input wire [4:0] adL,adR,
    input wire [1:0] CL,CR,
    output reg valid,
    output reg [1:0] class_out,
    output reg [4:0] next_node
);
    wire [1:0] chosen_class=direction ? CR : CL;
    wire [4:0] chosen_ad=direction ? adR : adL;
    // Class validity is authoritative. An invalid address alone is not a leaf.
    // Leaf mask: a valid class suppresses next_node even if AD contains a leaf ID.
    always @* begin
        valid=1'b0; class_out=2'd3; next_node=5'd31;
        if(internal_valid) begin
            if(chosen_class!=2'd3) begin valid=1'b1; class_out=chosen_class; end
            else if(chosen_ad!=5'd31) begin valid=1'b1; next_node=chosen_ad; end
        end
    end
endmodule

module v3_un #(parameter PAPER_TREE=0)(
    input wire [31:0] attr_bus,
    input wire [4:0] node,adL,adR,
    output wire direction, valid,
    output wire [1:0] class_out,
    output wire [4:0] next_node,
    output wire [1:0] CL,CR,
    output wire signed [10:0] score
);
    wire [31:0] weights;
    wire signed [9:0] thold;
    wire internal_valid;
    v3_a_memory A_Memory(node,internal_valid,weights,thold);
    v3_c_memory #(.PAPER_TREE(PAPER_TREE)) C_Memory(node,CL,CR);
    v3_m2 M2(attr_bus,weights,thold,score,direction);
    v3_decision Decision(internal_valid,direction,adL,adR,CL,CR,valid,class_out,next_node);
endmodule

// Input signals must be from a single, registered COMPARE epoch.
// case_id encodes actual parent child types: 1 NN, 2 NL, 3 LN, 4 LL.
// step_mode = actual number of internal-node decisions consumed (1 or 2);
// leaf_hit qualifies a class; invalid response is never reported as leaf.
// Parent C-shadow = latched CL/CR, direct leaf has priority over speculation.
module v3_selection(
    input wire parent_valid,parent_dir,
    input wire [1:0] parent_CL,parent_CR,
    input wire [4:0] parent_next,
    input wire [4:0] left_node,right_node,
    input wire left_valid,right_valid,
    input wire [1:0] left_class,right_class,
    input wire [4:0] left_next,right_next,
    output reg valid,leaf_hit,
    output reg [1:0] class_out,step_mode,
    output reg [4:0] next_node,
    output reg [2:0] case_id
);
    wire [1:0] direct_class=parent_dir ? parent_CR : parent_CL;
    wire [4:0] chosen_node=parent_dir ? right_node : left_node;
    wire child_valid=parent_dir ? right_valid : left_valid;
    wire [1:0] child_class=parent_dir ? right_class : left_class;
    wire [4:0] child_next=parent_dir ? right_next : left_next;
    always @* begin
        valid=1'b0; leaf_hit=1'b0; class_out=2'd3; next_node=5'd31; step_mode=2'd0;
        case ({(parent_CL!=2'd3),(parent_CR!=2'd3)})
            2'b00: case_id=3'd1;
            2'b01: case_id=3'd2;
            2'b10: case_id=3'd3;
            2'b11: case_id=3'd4;
            default: case_id=3'd0;
        endcase
        if(parent_valid) begin
            if(direct_class!=2'd3) begin
                valid=1'b1; leaf_hit=1'b1; class_out=direct_class; step_mode=2'd1;
            end else if(parent_next!=5'd31 && parent_next==chosen_node && child_valid) begin
                if(child_class!=2'd3) begin
                    valid=1'b1; leaf_hit=1'b1; class_out=child_class; step_mode=2'd2;
                end else if(child_next!=5'd31) begin
                    valid=1'b1; next_node=child_next; step_mode=2'd2;
                end
            end
        end
    end
endmodule
