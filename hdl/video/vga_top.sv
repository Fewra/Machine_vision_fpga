module vga_top #(
    // default res: 640x480 60Hz
    parameter int unsigned H_SYNC        = 96,
    parameter int unsigned H_BACK_PORCH  = 48,
    parameter int unsigned H_ACTIVE      = 640,
    parameter int unsigned H_FRONT_PORCH = 16,

    parameter int unsigned V_SYNC        = 2,
    parameter int unsigned V_BACK_PORCH  = 33,
    parameter int unsigned V_ACTIVE      = 480,
    parameter int unsigned V_FRONT_PORCH = 10,

    parameter bit H_SYNC_POL    = 1'b0,
    parameter bit V_SYNC_POL    = 1'b0
)(
    input logic        clk_pix_i,
    input logic        rst_i,
    
    input logic [4:0]  r_i,
    input logic [5:0]  g_i,
    input logic [4:0]  b_i,

    output logic [4:0] r_o,
    output logic [5:0] g_o,
    output logic [4:0] b_o,

    output logic       hsync_o,
    output logic       vsync_o,

    // additional useful outputs
    output logic [$clog2(H_ACTIVE)-1:0]  pix_active_x_o,
    output logic [$clog2(V_ACTIVE)-1:0]  pix_active_y_o,

    output logic                         video_active_o
);
    localparam int unsigned H_TOTAL = H_SYNC + H_BACK_PORCH + H_ACTIVE + H_FRONT_PORCH;
    localparam int unsigned V_TOTAL = V_SYNC + V_BACK_PORCH + V_ACTIVE + V_FRONT_PORCH;
    
    localparam int unsigned H_SYNC_END        = H_SYNC;
    localparam int unsigned H_BACK_PORCH_END  = H_SYNC + H_BACK_PORCH;
    localparam int unsigned H_ACTIVE_END      = H_SYNC + H_BACK_PORCH + H_ACTIVE;
    localparam int unsigned H_FRONT_PORCH_END = H_SYNC + H_BACK_PORCH + H_ACTIVE + H_FRONT_PORCH;

    localparam int unsigned V_SYNC_END        = V_SYNC;
    localparam int unsigned V_BACK_PORCH_END  = V_SYNC + V_BACK_PORCH;
    localparam int unsigned V_ACTIVE_END      = V_SYNC + V_BACK_PORCH + V_ACTIVE;
    localparam int unsigned V_FRONT_PORCH_END = V_SYNC + V_BACK_PORCH + V_ACTIVE + V_FRONT_PORCH;

    localparam int unsigned H_CNT_WIDTH = $clog2(H_TOTAL);
    localparam int unsigned V_CNT_WIDTH = $clog2(V_TOTAL);
    
    typedef enum logic [1:0] {
        SYNC_PULSE  = 2'b00,
        BACK_PORCH  = 2'b01,
        ACTIVE      = 2'b10,
        FRONT_PORCH = 2'b11,
        XXX         = 'x 
    } state_t;

    // Horizontal line logic
    logic [H_CNT_WIDTH-1:0] h_cnt;

    wire line_end = (h_cnt == H_TOTAL-1);

    always_ff @(posedge clk_pix_i) begin
        if(rst_i)
            h_cnt <= '0;
        else
            h_cnt <= (line_end) ? '0 : h_cnt + 1'b1;
    end

    // Horizontal FSM
    state_t h_state, h_next;

    always_ff @(posedge clk_pix_i) begin
        if (rst_i)
            h_state <= SYNC_PULSE;
        else
            h_state <= h_next;
    end

    always_comb begin : H_FSM
        h_next = h_state;
        case (h_state)
            SYNC_PULSE  : if (h_cnt == H_SYNC_END-1)        h_next = BACK_PORCH;
            BACK_PORCH  : if (h_cnt == H_BACK_PORCH_END-1)  h_next = ACTIVE;
            ACTIVE      : if (h_cnt == H_ACTIVE_END-1)      h_next = FRONT_PORCH;
            FRONT_PORCH : if (h_cnt == H_FRONT_PORCH_END-1) h_next = SYNC_PULSE;
            default :                                       h_next = XXX;
        endcase
        
    end
    
    assign hsync_o = (h_state == SYNC_PULSE) ? H_SYNC_POL : ~H_SYNC_POL;
    

    // Vertical line logic
    logic [V_CNT_WIDTH-1:0] v_cnt;

    wire last_line = (v_cnt == V_TOTAL-1);

    always_ff @(posedge clk_pix_i) begin
        if (rst_i)
            v_cnt <= '0;
        else if (line_end)
            v_cnt <= (last_line) ? '0 : v_cnt + 1'b1;
    end
    
    // Vertical FSM
    state_t v_state, v_next;

    always_ff @(posedge clk_pix_i) begin
        if (rst_i)
            v_state <= SYNC_PULSE;
        else if (line_end)
            v_state <= v_next;
    end

    always_comb begin : V_FSM
        v_next = v_state;
        case (v_state)
            SYNC_PULSE  : if (v_cnt == V_SYNC_END-1)        v_next = BACK_PORCH;
            BACK_PORCH  : if (v_cnt == V_BACK_PORCH_END-1)  v_next = ACTIVE;
            ACTIVE      : if (v_cnt == V_ACTIVE_END-1)      v_next = FRONT_PORCH;
            FRONT_PORCH : if (v_cnt == V_FRONT_PORCH_END-1) v_next = SYNC_PULSE;
            default :                                       v_next = XXX;
        endcase
        
    end
    
    assign vsync_o = (v_state == SYNC_PULSE) ? V_SYNC_POL : ~V_SYNC_POL;

    wire video_active = (h_state == ACTIVE && v_state == ACTIVE);
    assign video_active_o = video_active;

    // output logic
    always_comb begin
        r_o = '0;
        g_o = '0;
        b_o = '0;

        if (video_active) begin
            r_o = r_i;
            g_o = g_i;
            b_o = b_i;
        end
    end
    
    // coordinates output logic
    always_comb begin
        if (video_active) begin
            pix_active_x_o = h_cnt - H_BACK_PORCH_END;
            pix_active_y_o = v_cnt - V_BACK_PORCH_END;
        end else begin
            pix_active_x_o = '0;
            pix_active_y_o = '0;
        end
    end
endmodule