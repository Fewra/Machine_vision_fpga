module cv_wrapper #(
    parameter int unsigned H_ACTIVE = 640,
    parameter int unsigned V_ACTIVE = 480,
    parameter int unsigned AREA_T   = 300,

    parameter logic [4:0] T_B  = 5'd3,
    parameter logic [4:0] T_BG = 5'd2,
    parameter logic [4:0] T_BR = 5'd2,

    localparam int unsigned ADDR_WIDTH =
        $clog2(H_ACTIVE * V_ACTIVE),

    localparam int unsigned AREA_WIDTH =
        $clog2(H_ACTIVE * V_ACTIVE + 1),

    localparam int unsigned SX_MAX =
        ((H_ACTIVE-1)*H_ACTIVE / 2) * V_ACTIVE,
    localparam int unsigned SY_MAX =
        ((V_ACTIVE-1)*V_ACTIVE / 2) * H_ACTIVE,

    localparam int unsigned SX_CNT_WIDTH = $clog2(SX_MAX+1),
    localparam int unsigned SY_CNT_WIDTH = $clog2(SY_MAX+1),

    localparam int unsigned X_COORD_WIDTH = $clog2(H_ACTIVE),
    localparam int unsigned Y_COORD_WIDTH = $clog2(V_ACTIVE)
)(
    input  logic                  clk_i,
    input  logic                  rstn_i,

    input  logic                  cam_start_i,
    input  logic                  valid_i,
    input  logic [ADDR_WIDTH-1:0] addr_i,
    input  logic [15:0]           pixel_i,

    output logic                  mask_out,
    output logic                  pix_crosshair_o
);

    // Colour segmentation
    logic mask_valid;

    colour_seg #(
        .T_B  (T_B),
        .T_BG (T_BG),
        .T_BR (T_BR)
    ) u_colour_seg (
        .valid_i    (valid_i),

        .r_i        (pixel_i[15:11]),
        .g_i        (pixel_i[10:6]),
        .b_i        (pixel_i[4:0]),

        .bin_mask_o (mask_out),
        .valid_o    (mask_valid)
    );


    // Current pixel coordinates and frame end detection
    logic [X_COORD_WIDTH-1:0] x_coord;
    logic [Y_COORD_WIDTH-1:0] y_coord;
    logic                     frame_end;

    pix_coords #(
        .H_ACTIVE (H_ACTIVE),
        .V_ACTIVE (V_ACTIVE)
    ) u_pix_coords (
        .clk_i         (clk_i),
        .rstn_i        (rstn_i),

        .frame_start_i   (cam_start_i),
        .pixel_valid_i (valid_i),
        .addr_i        (addr_i),

        .x_coord_o     (x_coord),
        .y_coord_o     (y_coord),
        .frame_end_o   (frame_end)
    );


    // Object area accumulation
    logic [AREA_WIDTH-1:0] area;
    logic                  find_obj;

    area_accum #(
        .H_ACTIVE (H_ACTIVE),
        .V_ACTIVE (V_ACTIVE),
        .AREA_T   (AREA_T)
    ) u_area_accum (
        .clk_i       (clk_i),
        .rstn_i      (rstn_i),

        .mask_i      (mask_out),
        .valid_i     (mask_valid),
        .frame_start_i (cam_start_i),
        .frame_end_i (frame_end),

        .find_obj_o  (find_obj),
        .area_o      (area)
    );


    // First-order spatial moments accumulation
    logic [SX_CNT_WIDTH-1:0] sx;
    logic [SY_CNT_WIDTH-1:0] sy;

    sum_axes #(
        .H_ACTIVE (H_ACTIVE),
        .V_ACTIVE (V_ACTIVE)
    ) u_sum_axes (
        .clk_i         (clk_i),
        .rstn_i        (rstn_i),

        .valid_i       (mask_valid),
        .mask_i        (mask_out),
        .frame_start_i (cam_start_i),
        .frame_end_i   (frame_end),

        .x_coord_i     (x_coord),
        .y_coord_i     (y_coord),

        .sx_o          (sx),
        .sy_o          (sy)
    );


    // Align frame_end with registered area and spatial moments
    logic frame_end_d;

    always_ff @(posedge clk_i) begin
        if (!rstn_i)
            frame_end_d <= 1'b0;
        else
            frame_end_d <= frame_end;
    end


    // Centroid calculation
    logic [X_COORD_WIDTH-1:0] xc;
    logic [Y_COORD_WIDTH-1:0] yc;
    logic                     centroid_valid;

    centroid_calc #(
        .H_ACTIVE (H_ACTIVE),
        .V_ACTIVE (V_ACTIVE)
    ) u_centroid_calc (
        .clk_i       (clk_i),
        .rstn_i      (rstn_i),

        .find_obj_i  (find_obj),
        .area_i      (area),

        .sx_i        (sx),
        .sy_i        (sy),

        .frame_end_i (frame_end_d),

        .xc_o        (xc),
        .yc_o        (yc),
        .valid_o     (centroid_valid)
    );


    // Crosshair mask generation
    crosshair_overlay #(
        .H_ACTIVE (H_ACTIVE),
        .V_ACTIVE (V_ACTIVE)
    ) u_crosshair_overlay (
        .x_centr_i       (xc),
        .y_centr_i       (yc),
        .valid_i         (centroid_valid),

        .x_cur_i         (x_coord),
        .y_cur_i         (y_coord),

        .pix_crosshair_o (pix_crosshair_o)
    );

endmodule