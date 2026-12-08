
module i2c_com (
    input  wire        clock_i2c,
    input  wire        camera_rstn,
    input  wire [31:0] i2c_data,
    input  wire        start,

    output wire        ack,
    output reg         tr_end,
    output wire        i2c_sclk,
    inout  wire        i2c_sdat
);

    reg [5:0] cyc_count;
    reg       reg_sdat;
    reg       sclk;

    reg ack1;
    reg ack2;
    reg ack3;
    reg ack4;


    // ACK status:
    // 0 - all four bytes acknowledged
    // 1 - at least one byte not acknowledged
    assign ack = ack1 | ack2 | ack3 | ack4;


    // SCCB clock generation
    assign i2c_sclk = sclk |
                      (((cyc_count >= 6'd4) &&
                        (cyc_count <= 6'd39))
                        ? ~clock_i2c : 1'b0);


    // Open-drain SDA output
    assign i2c_sdat = reg_sdat ? 1'bz : 1'b0;


    // Transaction cycle counter
    always @(posedge clock_i2c or negedge camera_rstn) begin

        if (!camera_rstn) begin
            cyc_count <= 6'd63;
        end
        else begin

            if (!start)
                cyc_count <= 6'd0;

            else if (cyc_count < 6'd63)
                cyc_count <= cyc_count + 1'b1;

        end

    end


    // SCCB transaction control
    always @(posedge clock_i2c or negedge camera_rstn) begin

        if (!camera_rstn) begin

            tr_end   <= 1'b0;

            ack1     <= 1'b1;
            ack2     <= 1'b1;
            ack3     <= 1'b1;
            ack4     <= 1'b1;

            sclk     <= 1'b1;
            reg_sdat <= 1'b1;

        end
        else begin

            case (cyc_count)

                // Idle state
                0: begin

                    ack1     <= 1'b1;
                    ack2     <= 1'b1;
                    ack3     <= 1'b1;
                    ack4     <= 1'b1;

                    tr_end   <= 1'b0;
                    sclk     <= 1'b1;
                    reg_sdat <= 1'b1;

                end


                // START condition
                1: reg_sdat <= 1'b0;
                2: sclk     <= 1'b0;


                // Device address (8 bits)
                3:  reg_sdat <= i2c_data[31];
                4:  reg_sdat <= i2c_data[30];
                5:  reg_sdat <= i2c_data[29];
                6:  reg_sdat <= i2c_data[28];
                7:  reg_sdat <= i2c_data[27];
                8:  reg_sdat <= i2c_data[26];
                9:  reg_sdat <= i2c_data[25];
                10: reg_sdat <= i2c_data[24];


                // Release SDA for ACK1
                11: reg_sdat <= 1'b1;


                // Register address high byte
                12: begin

                    ack1     <= i2c_sdat;
                    reg_sdat <= i2c_data[23];

                end

                13: reg_sdat <= i2c_data[22];
                14: reg_sdat <= i2c_data[21];
                15: reg_sdat <= i2c_data[20];
                16: reg_sdat <= i2c_data[19];
                17: reg_sdat <= i2c_data[18];
                18: reg_sdat <= i2c_data[17];
                19: reg_sdat <= i2c_data[16];


                // Release SDA for ACK2
                20: reg_sdat <= 1'b1;


                // Register address low byte
                21: begin

                    ack2     <= i2c_sdat;
                    reg_sdat <= i2c_data[15];

                end

                22: reg_sdat <= i2c_data[14];
                23: reg_sdat <= i2c_data[13];
                24: reg_sdat <= i2c_data[12];
                25: reg_sdat <= i2c_data[11];
                26: reg_sdat <= i2c_data[10];
                27: reg_sdat <= i2c_data[9];
                28: reg_sdat <= i2c_data[8];


                // Release SDA for ACK3
                29: reg_sdat <= 1'b1;


                // Register data byte
                30: begin

                    ack3     <= i2c_sdat;
                    reg_sdat <= i2c_data[7];

                end

                31: reg_sdat <= i2c_data[6];
                32: reg_sdat <= i2c_data[5];
                33: reg_sdat <= i2c_data[4];
                34: reg_sdat <= i2c_data[3];
                35: reg_sdat <= i2c_data[2];
                36: reg_sdat <= i2c_data[1];
                37: reg_sdat <= i2c_data[0];


                // Release SDA for ACK4
                38: reg_sdat <= 1'b1;


                // Receive ACK4 and prepare STOP
                39: begin

                    ack4     <= i2c_sdat;
                    sclk     <= 1'b0;
                    reg_sdat <= 1'b0;

                end


                // STOP condition
                40: sclk <= 1'b1;

                41: begin

                    reg_sdat <= 1'b1;
                    tr_end   <= 1'b1;

                end


                // Hold current state
                default: begin
                end

            endcase
        end
    end
endmodule
