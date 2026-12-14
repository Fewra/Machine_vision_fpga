module colour_seg #(
    parameter logic [4:0] T_B  = 5'd3,
    parameter logic [4:0] T_BG = 5'd2,
    parameter logic [4:0] T_BR = 5'd2
)(
    input logic        valid_i,

    input  logic [4:0] r_i,
    input  logic [4:0] g_i,
    input  logic [4:0] b_i,

    output logic       bin_mask_o,

    output logic       valid_o
);
    wire T_B_cond  = {1'b0, b_i} >= T_B;
    wire T_BG_cond = {1'b0, b_i} >= (T_BG + g_i); // B - G >= T_BG
    wire T_BR_cond = {1'b0, b_i} >= (T_BR + r_i); // B - R >= T_BR

    assign bin_mask_o = T_B_cond & T_BG_cond & T_BR_cond;

    assign valid_o = valid_i;
endmodule