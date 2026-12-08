module frame_reader (
    input  logic        clk_pix_i,
    input  logic        rst_i,

    input  logic [9:0]  pix_active_x_i,
    input  logic [8:0]  pix_active_y_i,
    input  logic        video_active_i,

    output logic [18:0] frame_addr_o
);

    localparam logic [18:0] LAST_PIXEL_ADDR = 19'd307199;

    logic [18:0] current_addr;
    logic [18:0] next_addr;
    logic [18:0] next_line_addr;

    // Current pixel address
    assign current_addr = 19'd640 * pix_active_y_i
                         + pix_active_x_i;

    // Prefetch the next pixel
    assign next_addr = (current_addr == LAST_PIXEL_ADDR)
        ? 19'd0
        : current_addr + 19'd1;

    // Store the first pixel address of the next line
    always_ff @(posedge clk_pix_i) begin
        if (rst_i)
            next_line_addr <= '0;
        else if (video_active_i && pix_active_x_i == 10'd639)
            next_line_addr <= next_addr;
    end

    // Keep reading the next line's first pixel during blanking
    assign frame_addr_o = video_active_i
        ? next_addr
        : next_line_addr;

endmodule
