`timescale 1ns/1ps
// Equal single-vector external interfaces: no debug output or batch controls.
// These wrappers permit the synthesis tool to prune test/debug-only logic.
module parallel_un3_synth #(parameter PAPER_TREE=1)(
    input wire clock,reset,start,
    input wire [5:0] vector_id,
    output wire busy,done,error,
    output wire [1:0] result_class
);
    parallel_un3 #(.PAPER_TREE(PAPER_TREE),.SIX_STATE(0)) core(
        .clock(clock),.reset(reset),.start(start),.multi_mode(1'b0),
        .vector_id(vector_id),.first_vec_id(6'd0),.last_vec_id(6'd0),
        .done(done),.batch_done(),.error(error),.busy(busy),
        .cur_vec_id(),.result_class(result_class),.state_dbg(),.current_node_dbg(),
        .vector_start_dbg(),.round_commit_dbg(),.round_node_dbg(),.step_mode_dbg(),
        .case_id_dbg(),.leaf_node_dbg());
endmodule
module single_un_synth #(parameter PAPER_TREE=1)(
    input wire clock,reset,start,
    input wire [5:0] vector_id,
    output wire busy,done,error,
    output wire [1:0] result_class
);
    single_un #(.PAPER_TREE(PAPER_TREE)) core(
        .clock(clock),.reset(reset),.start(start),.vector_id(vector_id),
        .busy(busy),.done(done),.error(error),.result_class(result_class),
        .current_node(),.vector_start_dbg(),.round_commit_dbg(),.leaf_node_dbg());
endmodule
