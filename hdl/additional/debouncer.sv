module debouncer #(
    parameter int unsigned DEBOUNCE_CYCLES = 500_000
)(
    input  logic clk_i,
    input  logic rst_ni,
    input  logic btn_i,

    output logic btn_o,
    output logic pressed_o  // 1 cycle toggled output
);

    localparam int CNT_WIDTH = (DEBOUNCE_CYCLES > 1) ? $clog2(DEBOUNCE_CYCLES) : 1;
    localparam logic [CNT_WIDTH-1:0] CNT_MAX = CNT_WIDTH'(DEBOUNCE_CYCLES - 1);

    // Input synchronizer
    (* ASYNC_REG = "TRUE" *) logic [1:0] btn_sync;

    always_ff @(posedge clk_i) begin
        if (!rst_ni)
            btn_sync <= '0;
        else
            btn_sync <= {btn_sync[0], btn_i};
    end

    // Debounce logic
    logic [CNT_WIDTH-1:0] cnt;

    always_ff @(posedge clk_i) begin
        if (!rst_ni) begin
            cnt       <= '0;
            btn_o     <= 1'b0;
            pressed_o <= 1'b0;
        end else begin
            pressed_o <= 1'b0;

            if (btn_sync[1] == btn_o) begin
                cnt <= '0;
            end else if (cnt == CNT_MAX) begin
                cnt       <= '0;
                btn_o     <= btn_sync[1];
                pressed_o <= btn_sync[1];
            end else begin
                cnt <= cnt + 1'b1;
            end
        end
    end

endmodule