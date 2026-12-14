module sum_axes #(
    parameter int unsigned H_ACTIVE = 640,
    parameter int unsigned V_ACTIVE = 480,

    localparam int unsigned SX_MAX = ((H_ACTIVE-1)*H_ACTIVE / 2) * V_ACTIVE,
    localparam int unsigned SY_MAX = ((V_ACTIVE-1)*V_ACTIVE / 2) * H_ACTIVE,
    localparam int unsigned SX_CNT_WIDTH = $clog2(SX_MAX+1),
    localparam int unsigned SY_CNT_WIDTH = $clog2(SY_MAX+1)
)(
    input logic                        clk_i,
    input logic                        rstn_i,

    input logic                        valid_i,
    input logic                        mask_i,
    input logic                        frame_start_i,
    input logic                        frame_end_i,
    input logic [$clog2(H_ACTIVE)-1:0] x_coord_i,
    input logic [$clog2(V_ACTIVE)-1:0] y_coord_i,

    output logic [SX_CNT_WIDTH-1:0]    sx_o,
    output logic [SY_CNT_WIDTH-1:0]    sy_o
);
    
    logic [SX_CNT_WIDTH-1:0] sx_cnt;
    logic [SY_CNT_WIDTH-1:0] sy_cnt;
    
    logic [SX_CNT_WIDTH-1:0] sx_next;
    logic [SY_CNT_WIDTH-1:0] sy_next;

    // sx calc
    assign sx_next = (valid_i && mask_i) ? sx_cnt + x_coord_i : sx_cnt;
    
    always_ff @(posedge clk_i) begin
        if (!rstn_i) begin
            sx_cnt <= '0;
            sx_o   <= '0;
        end else if (frame_end_i) begin
            sx_o   <= sx_next;
            sx_cnt <= '0;
        end else if (frame_start_i)
            sx_cnt <= '0;
        else
            sx_cnt <= sx_next;
    end
    
    // sy calc
    assign sy_next = (valid_i && mask_i) ? sy_cnt + y_coord_i : sy_cnt;
    
    always_ff @(posedge clk_i) begin
        if (!rstn_i) begin
            sy_cnt <= '0;
            sy_o   <= '0;
        end else if (frame_end_i) begin
            sy_o   <= sy_next;
            sy_cnt <= '0;
        end else if (frame_start_i)
            sy_cnt <= '0;
        else
            sy_cnt <= sy_next;
    end

endmodule
