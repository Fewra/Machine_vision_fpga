module power_on_delay (
    input  wire clk_50M,
    input  wire reset_n,

    output reg  camera1_rstn,
    output reg  camera_pwnd,
    output reg  initial_en
);

    reg [18:0] cnt1;
    reg [15:0] cnt2;
    reg [19:0] cnt3;


    // Power-down release delay: ~5.24 ms
    always @(posedge clk_50M) begin

        if (!reset_n) begin

            cnt1        <= 19'd0;
            camera_pwnd <= 1'b1;

        end
        else if (cnt1 < 19'h40000) begin

            cnt1        <= cnt1 + 1'b1;
            camera_pwnd <= 1'b1;

        end
        else begin

            camera_pwnd <= 1'b0;

        end

    end


    // Camera reset release delay: ~1.31 ms
    always @(posedge clk_50M) begin

        if (!reset_n || camera_pwnd) begin

            cnt2         <= 16'd0;
            camera1_rstn <= 1'b0;

        end
        else if (cnt2 < 16'hFFFF) begin

            cnt2         <= cnt2 + 1'b1;
            camera1_rstn <= 1'b0;

        end
        else begin

            camera1_rstn <= 1'b1;

        end

    end


    // SCCB initialization delay: ~20.97 ms
    always @(posedge clk_50M) begin

        if (!reset_n || !camera1_rstn) begin

            cnt3       <= 20'd0;
            initial_en <= 1'b0;

        end
        else if (cnt3 < 20'hFFFFF) begin

            cnt3       <= cnt3 + 1'b1;
            initial_en <= 1'b0;

        end
        else begin

            initial_en <= 1'b1;

        end

    end

endmodule
