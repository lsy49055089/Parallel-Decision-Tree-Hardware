`timescale 1ns/1ps
// PAPER_TREE=0: legacy regression topology and class map.
// PAPER_TREE=1: exact Figure 2 topology, reconstructed class/weight fixture.
// 31 and 3 are reserved invalid node/class encodings.
module v3_ad_memory #(parameter PAPER_TREE=0)(
    input wire [4:0] node,
    output wire [4:0] adL, adR, leftL, leftR, rightL, rightR
);
    function [9:0] pair;
        input [4:0] n;
        begin
            case(n)
                0: pair={5'd1,5'd2};
                1: pair={5'd3,5'd4};
                2: pair={5'd5,5'd6};
                3: pair={5'd7,5'd8};
                5: pair=PAPER_TREE ? {5'd11,5'd12} : {5'd9,5'd10};
                6: pair=PAPER_TREE ? {5'd13,5'd14} : {5'd11,5'd12};
                7: pair=PAPER_TREE ? {5'd15,5'd16} : {5'd13,5'd14};
                12: pair=PAPER_TREE ? {5'd25,5'd26} : {5'd15,5'd16};
                default: pair={5'd31,5'd31};
            endcase
        end
    endfunction
    assign {adL,adR}=pair(node);
    assign {leftL,leftR}=pair(adL);
    assign {rightL,rightR}=pair(adR);
endmodule

module v3_a_memory(
    input wire [4:0] node,
    output reg internal_valid,
    output reg [31:0] weights,
    output reg signed [9:0] thold
);
    // Synthetic Q4.4 one-hot coefficients, not the original trained model.
    always @* begin
        internal_valid=1'b1; weights=32'd0; thold=10'sd0;
        case(node)
            0: weights[7:0]=8'd16;
            1,2: weights[15:8]=8'd16;
            3,5,6: weights[23:16]=8'd16;
            7,12: weights[31:24]=8'd16;
            default: internal_valid=1'b0;
        endcase
    end
endmodule

module v3_c_memory #(parameter PAPER_TREE=0)(
    input wire [4:0] node,
    output reg [1:0] CL,CR
);
    // C-Memory stores the classes of the LEFT and RIGHT CHILD, not self.
    // A 2'b11 entry means the child needs additional traversal (valid AD).
    always @* begin
        CL=2'd3; CR=2'd3;
        case(node)
            1: CR=2'd0;
            3: CR=2'd1;
            5: begin CL=2'd2; CR=PAPER_TREE ? 2'd3 : 2'd1; end
            6: begin CL=PAPER_TREE ? 2'd0 : 2'd0; CR=PAPER_TREE ? 2'd1 : 2'd3; end
            7: begin CL=PAPER_TREE ? 2'd0 : 2'd1; CR=2'd2; end
            12: begin CL=2'd2; CR=PAPER_TREE ? 2'd1 : 2'd0; end
            default: begin CL=2'd3; CR=2'd3; end
        endcase
    end
endmodule

module v3_i_memory #(parameter PAPER_TREE=0)(
    input wire [5:0] vec_id,
    output reg [31:0] attr_bus
);
    reg signed [7:0] x0,x1,x2,x3;
    always @* begin
        x0=8'sd16; x1=8'sd16; x2=8'sd16; x3=8'sd16;
        case (vec_id % 9)
            0: begin x0=-8'sd16; end
            1: begin x0=-8'sd16; x1=-8'sd16; end
            2: begin x0=-8'sd16; x1=-8'sd16; x2=-8'sd16; x3=-8'sd16; end
            3: begin x0=-8'sd16; x1=-8'sd16; x2=-8'sd16; end
            4: begin x1=-8'sd16; x2=-8'sd16; end
            5: begin x1=-8'sd16; if(PAPER_TREE) x3=-8'sd16; end
            6: begin if(PAPER_TREE) x1=-8'sd16; else x2=-8'sd16; end
            7: begin if(PAPER_TREE) x2=-8'sd16; else x3=-8'sd16; end
            8: begin end
            default: begin end
        endcase
        attr_bus={x3,x2,x1,x0};
    end
endmodule
