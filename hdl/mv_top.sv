module mv_top (
    // Board clock and reset
    input  logic        sys_clock,
    input  logic        rst_n,
    input  logic        change_img_button,

    // OV5640 DVP interface
    input  logic        pclk,
    input  logic        vsync,
    input  logic        href,
    input  logic [7:0]  d,

    // OV5640 clock, control and SCCB
    output logic        xclk,
    output logic        reset,
    output logic        pwdn,
    output logic        sioc,
    inout  wire         siod,

    // Configuration status LED (active low)
    output logic        config_finished,

    // VGA RGB565 interface
    output logic [4:0]  vga_r,
    output logic [5:0]  vga_g,
    output logic [4:0]  vga_b,
    output logic        vga_hsync,
    output logic        vga_vsync
);

    localparam logic [18:0] LAST_PIXEL_ADDR = 19'd307199;

    // Clocking Wizard: 50 MHz input, three MMCM outputs.
    logic clk_sys;
    logic clk_cam;
    logic clk_pix;
    logic mmcm_locked;

    clk_wiz_0 u_clk_wiz (
        .sys_clk_in (sys_clock),
        .resetn     (rst_n),
        .locked     (mmcm_locked),
        .clk_sys_o  (clk_sys),   // 50 MHz
        .clk_cam_o  (clk_cam),   // 25 MHz
        .clk_pix_o  (clk_pix)    // ~25.175 MHz
    );

    // Asynchronous reset assertion, synchronous release per domain.
    logic system_run_n;
    logic sys_rst_n;
    logic pix_rst_n;
    logic capture_rst_n;
    logic reg_conf_done;

    assign system_run_n = rst_n & mmcm_locked;

    cv_reset_sync u_sys_reset (
        .clk         (clk_sys),
        .async_rst_n (system_run_n),
        .sync_rst_n  (sys_rst_n)
    );

    cv_reset_sync u_pix_reset (
        .clk         (clk_pix),
        .async_rst_n (system_run_n),
        .sync_rst_n  (pix_rst_n)
    );

    // Keep capture in reset until SCCB configuration has completed.
    cv_reset_sync u_capture_reset (
        .clk         (pclk),
        .async_rst_n (system_run_n & reg_conf_done),
        .sync_rst_n  (capture_rst_n)
    );

    // Forward the camera clock using the Artix-7 output DDR register.
    ODDR #(
        .DDR_CLK_EDGE ("SAME_EDGE"),
        .INIT         (1'b0),
        .SRTYPE       ("SYNC")
    ) u_xclk (
        .C  (clk_cam),
        .CE (1'b1),
        .D1 (1'b1),
        .D2 (1'b0),
        .R  (1'b0),
        .S  (1'b0),
        .Q  (xclk)
    );

    // Camera power-on sequence (50 MHz).
    logic camera_rst_n;
    logic camera_pwdn;
    logic initial_en;

    power_on_delay u_power_on_delay (
        .clk_50M      (clk_sys),
        .reset_n      (sys_rst_n),
        .camera1_rstn (camera_rst_n),
        .camera_pwnd  (camera_pwdn),
        .initial_en   (initial_en)
    );

    // Force safe camera control levels even if the MMCM clocks stop.
    assign reset = sys_rst_n & camera_rst_n;
    assign pwdn  = ~sys_rst_n | camera_pwdn;

    // Camera register configuration (25 MHz).
    // i2c_com is instantiated internally by reg_config.
    reg_config u_reg_config (
        .clk_25M           (clk_cam),
        .camera_rstn       (reset),
        .initial_en        (initial_en),
        .reg_conf_done     (reg_conf_done),
        .i2c_sclk          (sioc),
        .i2c_sdat          (siod),
        .clock_20k         (),
        .reg_conf_done_reg ()
    );

    assign config_finished = ~(sys_rst_n & reg_conf_done);

    // Camera capture: one RGB565 pixel per two active PCLK cycles.
    logic [18:0] wr_addr;
    logic [15:0] wr_pixel;
    logic        wr_valid;
    logic        wr_en;

    assign wr_en = capture_rst_n & wr_valid;

    ov5640_capture u_capture (
        .pclk  (pclk),
        .rst_n (capture_rst_n),
        .vsync (vsync),
        .href  (href),
        .d     (d),
        .addr  (wr_addr),
        .dout  (wr_pixel),
        .we    (wr_valid)
    );

    // Display mode selection: original image or binary mask.
    logic btn_pressed;
    logic show_mask_sys;

    debouncer #(
        .DEBOUNCE_CYCLES (500_000)
    ) u_debouncer (
        .clk_i     (clk_sys),
        .rst_ni    (sys_rst_n),
        .btn_i     (~change_img_button),
        .btn_o     (),
        .pressed_o (btn_pressed)
    );

    // Toggle display mode on each confirmed button press.
    always_ff @(posedge clk_sys) begin
        if (!sys_rst_n)
            show_mask_sys <= 1'b0;
        else if (btn_pressed)
            show_mask_sys <= ~show_mask_sys;
    end

    // Synchronize display mode into the PCLK domain.
    (* ASYNC_REG = "TRUE" *) logic [1:0] show_mask_sync;

    always_ff @(posedge pclk or negedge capture_rst_n) begin
        if (!capture_rst_n)
            show_mask_sync <= '0;
        else
            show_mask_sync <= {show_mask_sync[0], show_mask_sys};
    end

    // Apply display mode only during camera frame synchronization.
    logic show_mask_cam;

    always_ff @(posedge pclk or negedge capture_rst_n) begin
        if (!capture_rst_n)
            show_mask_cam <= 1'b0;
        else if (vsync)
            show_mask_cam <= show_mask_sync[1];
    end

    // Computer vision processing.
    logic mask_pix;
    logic crosshair_pix;

    cv_wrapper #(
        .H_ACTIVE (640),
        .V_ACTIVE (480),
        .AREA_T   (300),

        .T_B      (5'd3),
        .T_BG     (5'd2),
        .T_BR     (5'd2)
    ) u_cv_wrapper (
        .clk_i           (pclk),
        .rstn_i          (capture_rst_n),

        .cam_start_i     (vsync),
        .valid_i         (wr_en),
        .addr_i          (wr_addr),
        .pixel_i         (wr_pixel),

        .mask_out        (mask_pix),
        .pix_crosshair_o (crosshair_pix)
    );

    // Select pixel data for the frame buffer.
    // The green crosshair has priority in both display modes.
    logic [15:0] fb_pixel;

    assign fb_pixel = crosshair_pix ? 16'h07E0 :
                      show_mask_cam ? {16{mask_pix}} :
                      wr_pixel;

    // Frame buffer: 307200 x 16, independent clocks, read latency = 1.
    logic [18:0] rd_addr;
    logic [15:0] rd_pixel;

    frame_buffer u_frame_buffer (
        .clka  (pclk),
        .wea   (wr_en),
        .addra (wr_addr),
        .dina  (fb_pixel),
        .clkb  (clk_pix),
        .addrb (rd_addr),
        .doutb (rd_pixel)
    );

    // Suppress video until the last pixel of the first frame is written.
    // This is a sticky startup flag, not a double-buffer handshake.
    logic first_frame_written;

    (* ASYNC_REG = "TRUE" *) logic [1:0] frame_ready_sync;

    always_ff @(posedge pclk or negedge capture_rst_n) begin
        if (!capture_rst_n)
            first_frame_written <= 1'b0;
        else if (wr_en && (wr_addr == LAST_PIXEL_ADDR))
            first_frame_written <= 1'b1;
    end

    always_ff @(posedge clk_pix or negedge pix_rst_n) begin
        if (!pix_rst_n)
            frame_ready_sync <= 2'b00;
        else
            frame_ready_sync <= {frame_ready_sync[0], first_frame_written};
    end

    // VGA pixel coordinates
    logic [9:0] pix_x;
    logic [8:0] pix_y;
    logic       video_active;

    // Suppress video until the first frame is written.
    wire [15:0] vga_pixel = frame_ready_sync[1] ? rd_pixel : 16'h0000;

    // VGA controller
    vga_top u_vga (
        .clk_pix_i      (clk_pix),
        .rst_i          (~pix_rst_n),

        .r_i            (vga_pixel[15:11]),
        .g_i            (vga_pixel[10:5]),
        .b_i            (vga_pixel[4:0]),

        .r_o            (vga_r),
        .g_o            (vga_g),
        .b_o            (vga_b),
        .hsync_o        (vga_hsync),
        .vsync_o        (vga_vsync),

        .pix_active_x_o (pix_x),
        .pix_active_y_o (pix_y),
        .video_active_o (video_active)
    );

    // Frame reader: address calculation and pixel prefetch.
    frame_reader u_frame_reader (
        .clk_pix_i      (clk_pix),
        .rst_i          (~pix_rst_n),
        .pix_active_x_i (pix_x),
        .pix_active_y_i (pix_y),
        .video_active_i (video_active),
        .frame_addr_o   (rd_addr)
    );

endmodule


// Two-flop reset synchronizer: assert asynchronously, release on clk.
// Defined in this file; no separate source file is required.
module cv_reset_sync (
    input  logic clk,
    input  logic async_rst_n,
    output logic sync_rst_n
);

    (* ASYNC_REG = "TRUE" *) logic [1:0] sync_ff = 2'b00;

    always_ff @(posedge clk or negedge async_rst_n) begin
        if (!async_rst_n)
            sync_ff <= 2'b00;
        else
            sync_ff <= {sync_ff[0], 1'b1};
    end

    assign sync_rst_n = sync_ff[1];

endmodule