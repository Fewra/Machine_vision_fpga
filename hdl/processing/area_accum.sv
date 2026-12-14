module area_accum #(
    parameter int unsigned H_ACTIVE = 640,
    parameter int unsigned V_ACTIVE = 480,
    parameter int unsigned AREA_T   = 300
)(
    input  logic clk_i,
    input  logic rstn_i,

    input  logic mask_i,
    input  logic valid_i,
    input  logic cam_start_i,
    input  logic frame_end_i,

    output logic find_obj_o,
    output logic [$clog2(H_ACTIVE*V_ACTIVE+1)-1:0] area_o
);

    localparam int unsigned AREA_WIDTH = $clog2(H_ACTIVE * V_ACTIVE + 1);

    logic [AREA_WIDTH-1:0] area_cnt;
    logic [AREA_WIDTH-1:0] area_next;

    assign area_next = (valid_i && mask_i) ? area_cnt + 1'b1 : area_cnt;

    // Area accumulation
    always_ff @(posedge clk_i) begin
        if (!rstn_i) begin
            area_cnt <= '0;
            area_o   <= '0;
        end else if (frame_end_i) begin
            area_o   <= area_next;
            area_cnt <= '0;
        end else if (cam_start_i) begin
            area_cnt <= '0;
        end else begin
            area_cnt <= area_next;
        end
    end

    // Object detection
    assign find_obj_o = (area_o >= AREA_T);

endmodule