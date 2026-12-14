module centroid_calc #(
    parameter int unsigned H_ACTIVE = 640,
    parameter int unsigned V_ACTIVE = 480,

    localparam int unsigned AREA_WIDTH = $clog2(H_ACTIVE * V_ACTIVE + 1),

    localparam int unsigned SX_MAX = ((H_ACTIVE-1)*H_ACTIVE / 2) * V_ACTIVE,
    localparam int unsigned SY_MAX = ((V_ACTIVE-1)*V_ACTIVE / 2) * H_ACTIVE,
    localparam int unsigned SX_CNT_WIDTH = $clog2(SX_MAX+1),
    localparam int unsigned SY_CNT_WIDTH = $clog2(SY_MAX+1),

    localparam int unsigned X_COORD_WIDTH = $clog2(H_ACTIVE),
    localparam int unsigned Y_COORD_WIDTH = $clog2(V_ACTIVE)
)(
    input logic                      clk_i,
    input logic                      rstn_i,

    input logic                      find_obj_i,
    input logic [AREA_WIDTH-1:0]     area_i,

    input logic [SX_CNT_WIDTH-1:0]   sx_i,
    input logic [SY_CNT_WIDTH-1:0]   sy_i,

    input logic                      frame_end_i,

    output logic [X_COORD_WIDTH-1:0] xc_o,
    output logic [Y_COORD_WIDTH-1:0] yc_o,
    output logic                     valid_o
);

    wire start_calc = frame_end_i && find_obj_i;

    // Center mass X coordinate logic
    logic        m_axis_divisor_xc_tvalid;
    logic [23:0] m_axis_divisor_xc_tdata;
    logic        m_axis_dividend_xc_tvalid;
    logic [31:0] m_axis_dividend_xc_tdata;

    logic        s_axis_dout_xc_tvalid;
    logic [55:0] s_axis_dout_xc_tdata;

    assign m_axis_divisor_xc_tvalid  = start_calc;
    assign m_axis_dividend_xc_tvalid = start_calc;
    assign m_axis_divisor_xc_tdata   = area_i;
    assign m_axis_dividend_xc_tdata  = sx_i;
    
    div_gen_centr div_gen_centr_inst_xc (
        .aclk(clk_i),
        .aresetn(rstn_i),
        .s_axis_divisor_tvalid(m_axis_divisor_xc_tvalid),
        .s_axis_divisor_tdata(m_axis_divisor_xc_tdata),
        .s_axis_dividend_tvalid(m_axis_dividend_xc_tvalid),
        .s_axis_dividend_tdata(m_axis_dividend_xc_tdata),
        .m_axis_dout_tvalid(s_axis_dout_xc_tvalid),
        .m_axis_dout_tdata(s_axis_dout_xc_tdata)
    );

    always_ff @(posedge clk_i) begin
        if (!rstn_i)
            xc_o <= '0;
        else if (s_axis_dout_xc_tvalid)
            xc_o <= s_axis_dout_xc_tdata[24 +: X_COORD_WIDTH];
    end

    
    // Сenter mass Y coordinate logic
    logic        m_axis_divisor_yc_tvalid;
    logic [23:0] m_axis_divisor_yc_tdata;
    logic        m_axis_dividend_yc_tvalid;
    logic [31:0] m_axis_dividend_yc_tdata;

    logic        s_axis_dout_yc_tvalid;
    logic [55:0] s_axis_dout_yc_tdata;

    assign m_axis_divisor_yc_tvalid  = start_calc;
    assign m_axis_dividend_yc_tvalid = start_calc;
    assign m_axis_divisor_yc_tdata   = area_i;
    assign m_axis_dividend_yc_tdata  = sy_i;

    div_gen_centr div_gen_centr_inst_yc (
        .aclk(clk_i),
        .aresetn(rstn_i),
        .s_axis_divisor_tvalid(m_axis_divisor_yc_tvalid),
        .s_axis_divisor_tdata(m_axis_divisor_yc_tdata),
        .s_axis_dividend_tvalid(m_axis_dividend_yc_tvalid),
        .s_axis_dividend_tdata(m_axis_dividend_yc_tdata),
        .m_axis_dout_tvalid(s_axis_dout_yc_tvalid),
        .m_axis_dout_tdata(s_axis_dout_yc_tdata)
    );

    always_ff @(posedge clk_i) begin
        if (!rstn_i)
            yc_o <= '0;
        else if (s_axis_dout_yc_tvalid)
            yc_o <= s_axis_dout_yc_tdata[24 +: Y_COORD_WIDTH];
    end

    // Out valid logic
    always_ff @(posedge clk_i) begin
        if (!rstn_i)
            valid_o <= '0;
        else if (frame_end_i && !find_obj_i )
            valid_o <= '0;
        else if (s_axis_dout_xc_tvalid && s_axis_dout_yc_tvalid)
            valid_o <= 1'b1;
    end

endmodule
