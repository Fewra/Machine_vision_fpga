module crosshair_overlay #(
    parameter int unsigned H_ACTIVE = 640,
    parameter int unsigned V_ACTIVE = 480,
    parameter int unsigned ARM_LEN  = 4,

    localparam int unsigned X_COORD_WIDTH = $clog2(H_ACTIVE),
    localparam int unsigned Y_COORD_WIDTH = $clog2(V_ACTIVE)
)(
    input  logic [X_COORD_WIDTH-1:0] x_centr_i,
    input  logic [Y_COORD_WIDTH-1:0] y_centr_i,
    input  logic                     valid_i,

    input  logic [X_COORD_WIDTH-1:0] x_cur_i,
    input  logic [Y_COORD_WIDTH-1:0] y_cur_i,

    output logic                     pix_crosshair_o
);

    logic [X_COORD_WIDTH-1:0] dx;
    logic [Y_COORD_WIDTH-1:0] dy;

    // Absolute coordinate differences
    assign dx = (x_cur_i >= x_centr_i) ? x_cur_i - x_centr_i : x_centr_i - x_cur_i;

    assign dy = (y_cur_i >= y_centr_i) ? y_cur_i - y_centr_i : y_centr_i - y_cur_i;

    // Crosshair mask
    assign pix_crosshair_o = valid_i &&
                            (((dx == '0) && (dy <= ARM_LEN)) ||
                             ((dy == '0) && (dx <= ARM_LEN)));

endmodule