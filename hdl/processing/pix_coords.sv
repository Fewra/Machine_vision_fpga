module pix_coords #(
    parameter int unsigned H_ACTIVE = 640,
    parameter int unsigned V_ACTIVE = 480,

    localparam int unsigned X_COORD_WIDTH = $clog2(H_ACTIVE),
    localparam int unsigned Y_COORD_WIDTH = $clog2(V_ACTIVE)
)(
    input  logic                                 clk_i,
    input  logic                                 rstn_i,

    input  logic                                 frame_start_i,
    input  logic                                 pixel_valid_i,
    input  logic [$clog2(H_ACTIVE*V_ACTIVE)-1:0] addr_i,

    output logic [X_COORD_WIDTH-1:0]             x_coord_o,
    output logic [Y_COORD_WIDTH-1:0]             y_coord_o,
    output logic                                 frame_end_o
);

    localparam int unsigned LAST_PIXEL_ADDR = H_ACTIVE * V_ACTIVE - 1;

    // Pixel coordinate counters
    // pixels arrive every second clock cycle
    always_ff @(posedge clk_i) begin
        if (!rstn_i || frame_start_i) begin
            x_coord_o <= '0;
            y_coord_o <= '0;
        end else if (pixel_valid_i) begin
            if (x_coord_o == H_ACTIVE - 1) begin
                x_coord_o <= '0;

                if (y_coord_o == V_ACTIVE - 1)
                    y_coord_o <= '0;
                else
                    y_coord_o <= y_coord_o + 1'b1;
            end else begin
                x_coord_o <= x_coord_o + 1'b1;
            end
        end
    end

    // Last valid pixel of the frame
    assign frame_end_o = pixel_valid_i && (addr_i == LAST_PIXEL_ADDR);

endmodule