// OV5640 configuration: 640x480, RGB565 (MSB first).
// Register sequence adapted from the supplied YJ-Guan project.
// clock_20k retains its original port name; its actual rate is 10 kHz.
module reg_config (
    input  wire clk_25M,
    input  wire camera_rstn,
    input  wire initial_en,
    output wire reg_conf_done,
    output wire i2c_sclk,
    inout  wire i2c_sdat,
    output reg  clock_20k,
    output reg  reg_conf_done_reg
);

    localparam [8:0] REG_COUNT = 9'd251;
    localparam [10:0] CLK_HALF_PERIOD = 11'd1250;
    localparam [5:0] RESET_WAIT_CYCLES = 6'd50; // 5 ms at 10 kHz

    localparam [1:0] SEND_REG   = 2'd0,
                     WAIT_END   = 2'd1,
                     NEXT_REG   = 2'd2,
                     WAIT_RESET = 2'd3;

    reg [8:0]  reg_index;
    reg [10:0] clock_20k_cnt;
    reg [1:0]  config_step;
    reg [5:0]  reset_wait_cnt;
    reg [31:0] i2c_data;
    reg [23:0] reg_data;
    reg        start;
    wire       ack;
    wire       tr_end;

    // Asynchronous assertion, synchronous release in the 25 MHz domain.
    (* ASYNC_REG = "TRUE" *) reg [1:0] reset_sync;
    wire cfg_rst_n = reset_sync[1];

    always @(posedge clk_25M or negedge camera_rstn) begin
        if (!camera_rstn)
            reset_sync <= 2'b00;
        else
            reset_sync <= {reset_sync[0], 1'b1};
    end

    // The slow clock stays low during reset. Its first rising edge
    // occurs 1250 input clocks after cfg_rst_n is released.
    always @(posedge clk_25M or negedge cfg_rst_n) begin
        if (!cfg_rst_n) begin
            clock_20k     <= 1'b0;
            clock_20k_cnt <= 11'd0;
        end else if (clock_20k_cnt == CLK_HALF_PERIOD - 11'd1) begin
            clock_20k     <= ~clock_20k;
            clock_20k_cnt <= 11'd0;
        end else begin
            clock_20k_cnt <= clock_20k_cnt + 1'b1;
        end
    end

    // initial_en originates in the 50 MHz power-on sequencer.
    (* ASYNC_REG = "TRUE" *) reg [1:0] initial_en_sync;
    always @(posedge clock_20k or negedge cfg_rst_n) begin
        if (!cfg_rst_n)
            initial_en_sync <= 2'b00;
        else
            initial_en_sync <= {initial_en_sync[0], initial_en};
    end

    i2c_com u1 (
        .clock_i2c  (clock_20k),
        .camera_rstn(cfg_rst_n),
        .ack        (ack),
        .i2c_data   (i2c_data),
        .start      (start),
        .tr_end     (tr_end),
        .i2c_sclk   (i2c_sclk),
        .i2c_sdat   (i2c_sdat)
    );

    assign reg_conf_done = reg_conf_done_reg;

    // Configuration FSM. The ACK output is diagnostic only;
    // completion indicates that all writes have been issued.
    always @(posedge clock_20k or negedge cfg_rst_n) begin
        if (!cfg_rst_n) begin
            config_step       <= SEND_REG;
            start             <= 1'b0;
            reg_index         <= 9'd0;
            reg_conf_done_reg <= 1'b0;
            i2c_data          <= 32'd0;
            reset_wait_cnt    <= 6'd0;
        end else if (!reg_conf_done_reg) begin
            case (config_step)
                SEND_REG: begin
                    if (reg_index == REG_COUNT) begin
                        reg_conf_done_reg <= 1'b1;
                    end else if (initial_en_sync[1]) begin
                        i2c_data    <= {8'h78, reg_data};
                        start       <= 1'b1;
                        config_step <= WAIT_END;
                    end
                end

                WAIT_END: begin
                    if (tr_end) begin
                        start       <= 1'b0;
                        config_step <= NEXT_REG;
                    end
                end

                NEXT_REG: begin
                    // Index 1 writes 0x3008 = 0x82 (software reset).
                    if (reg_index == 9'd1) begin
                        reset_wait_cnt <= 6'd0;
                        config_step    <= WAIT_RESET;
                    end else begin
                        reg_index   <= reg_index + 1'b1;
                        config_step <= SEND_REG;
                    end
                end

                WAIT_RESET: begin
                    if (reset_wait_cnt == RESET_WAIT_CYCLES - 6'd1) begin
                        reg_index   <= reg_index + 1'b1;
                        config_step <= SEND_REG;
                    end else begin
                        reset_wait_cnt <= reset_wait_cnt + 1'b1;
                    end
                end
            endcase
        end
    end

    // Register LUT: {16-bit register address, 8-bit register value}.
    always @* begin
        case (reg_index)
            // System and sensor initialization
            9'd0: reg_data = 24'h310311; // Select system clock from pad
            9'd1: reg_data = 24'h300882; // Software reset; followed by a 5 ms wait
            9'd2: reg_data = 24'h300842; // Software power down
            9'd3: reg_data = 24'h310303; // Select PLL system clock
            9'd4: reg_data = 24'h3017FF; // FREX, Vsync, HREF, PCLK, D[9:6] output enable
            9'd5: reg_data = 24'h3018FF; // D[5:0], GPIO[1:0] output enable
            9'd6: reg_data = 24'h30341A; // MIPI 10-bit
            9'd7: reg_data = 24'h303713; // PLL root divider, bit[4], PLL pre-divider, bit[3:0]
            9'd8: reg_data = 24'h310801; // PCLK root divider, bit[5:4], SCLK2x root divider, bit[3:2] // SCLK root divider, bit[1:0]
            9'd9: reg_data = 24'h363036;
            9'd10: reg_data = 24'h36310E;
            9'd11: reg_data = 24'h3632E2;
            9'd12: reg_data = 24'h363312;
            9'd13: reg_data = 24'h3621E0;
            9'd14: reg_data = 24'h3704A0;
            9'd15: reg_data = 24'h37035A;
            9'd16: reg_data = 24'h371578;
            9'd17: reg_data = 24'h371701;
            9'd18: reg_data = 24'h370B60;
            9'd19: reg_data = 24'h37051A;
            9'd20: reg_data = 24'h390502;
            9'd21: reg_data = 24'h390610;
            9'd22: reg_data = 24'h39010A;
            9'd23: reg_data = 24'h373112;
            9'd24: reg_data = 24'h360008; // VCM control
            9'd25: reg_data = 24'h360133; // VCM control
            9'd26: reg_data = 24'h302D60; // system control
            9'd27: reg_data = 24'h362052;
            9'd28: reg_data = 24'h371B20;
            9'd29: reg_data = 24'h471C50;
            9'd30: reg_data = 24'h3A1343; // pre-gain = 1.047x
            9'd31: reg_data = 24'h3A1800; // gain ceiling
            9'd32: reg_data = 24'h3A19F8; // gain ceiling = 15.5x
            9'd33: reg_data = 24'h363513;
            9'd34: reg_data = 24'h363603;
            9'd35: reg_data = 24'h363440;
            9'd36: reg_data = 24'h362201; // 50/60Hz detection     50/60Hz
            9'd37: reg_data = 24'h3C0134; // Band auto, bit[7]
            9'd38: reg_data = 24'h3C0428; // threshold low sum
            9'd39: reg_data = 24'h3C0598; // threshold high sum
            9'd40: reg_data = 24'h3C0600; // light meter 1 threshold[15:8]
            9'd41: reg_data = 24'h3C0708; // light meter 1 threshold[7:0]
            9'd42: reg_data = 24'h3C0800; // light meter 2 threshold[15:8]
            9'd43: reg_data = 24'h3C091C; // light meter 2 threshold[7:0]
            9'd44: reg_data = 24'h3C0A9C; // sample number[15:8]
            9'd45: reg_data = 24'h3C0B40; // sample number[7:0]
            // Image pipeline setup
            9'd46: reg_data = 24'h381000; // Timing Hoffset[11:8]
            9'd47: reg_data = 24'h381110; // Timing Hoffset[7:0]
            9'd48: reg_data = 24'h381200; // Timing Voffset[10:8]
            9'd49: reg_data = 24'h370864;
            9'd50: reg_data = 24'h400102; // BLC start from line 2
            9'd51: reg_data = 24'h40051A; // BLC always update
            9'd52: reg_data = 24'h300000; // enable blocks
            9'd53: reg_data = 24'h3004FF; // enable clocks
            9'd54: reg_data = 24'h300E58; // MIPI power down, DVP enable
            9'd55: reg_data = 24'h302E00;
            9'd56: reg_data = 24'h430061; // RGB565, high byte first
            9'd57: reg_data = 24'h501F01; // ISP RGB
            9'd58: reg_data = 24'h440E00;
            9'd59: reg_data = 24'h5000A7; // Lenc on, raw gamma on, BPC on, WPC on, CIP on // AEC target
            9'd60: reg_data = 24'h3A0F30; // stable range in high
            9'd61: reg_data = 24'h3A1028; // stable range in low
            9'd62: reg_data = 24'h3A1B30; // stable range out high
            9'd63: reg_data = 24'h3A1E26; // stable range out low
            9'd64: reg_data = 24'h3A1160; // fast zone high
            9'd65: reg_data = 24'h3A1F14; // fast zone low// Lens correction for ?
            // Lens correction
            9'd66: reg_data = 24'h580023;
            9'd67: reg_data = 24'h580114;
            9'd68: reg_data = 24'h58020F;
            9'd69: reg_data = 24'h58030F;
            9'd70: reg_data = 24'h580412;
            9'd71: reg_data = 24'h580526;
            9'd72: reg_data = 24'h58060C;
            9'd73: reg_data = 24'h580708;
            9'd74: reg_data = 24'h580805;
            9'd75: reg_data = 24'h580905;
            9'd76: reg_data = 24'h580A08;
            9'd77: reg_data = 24'h580B0D;
            9'd78: reg_data = 24'h580C08;
            9'd79: reg_data = 24'h580D03;
            9'd80: reg_data = 24'h580E00;
            9'd81: reg_data = 24'h580F00;
            9'd82: reg_data = 24'h581003;
            9'd83: reg_data = 24'h581109;
            9'd84: reg_data = 24'h581207;
            9'd85: reg_data = 24'h581303;
            9'd86: reg_data = 24'h581400;
            9'd87: reg_data = 24'h581501;
            9'd88: reg_data = 24'h581603;
            9'd89: reg_data = 24'h581708;
            9'd90: reg_data = 24'h58180D;
            9'd91: reg_data = 24'h581908;
            9'd92: reg_data = 24'h581A05;
            9'd93: reg_data = 24'h581B06;
            9'd94: reg_data = 24'h581C08;
            9'd95: reg_data = 24'h581D0E;
            9'd96: reg_data = 24'h581E29;
            9'd97: reg_data = 24'h581F17;
            9'd98: reg_data = 24'h582011;
            9'd99: reg_data = 24'h582111;
            9'd100: reg_data = 24'h582215;
            9'd101: reg_data = 24'h582328;
            9'd102: reg_data = 24'h582446;
            9'd103: reg_data = 24'h582526;
            9'd104: reg_data = 24'h582608;
            9'd105: reg_data = 24'h582726;
            9'd106: reg_data = 24'h582864;
            9'd107: reg_data = 24'h582926;
            9'd108: reg_data = 24'h582A24;
            9'd109: reg_data = 24'h582B22;
            9'd110: reg_data = 24'h582C24;
            9'd111: reg_data = 24'h582D24;
            9'd112: reg_data = 24'h582E06;
            9'd113: reg_data = 24'h582F22;
            9'd114: reg_data = 24'h583040;
            9'd115: reg_data = 24'h583142;
            9'd116: reg_data = 24'h583224;
            9'd117: reg_data = 24'h583326;
            9'd118: reg_data = 24'h583424;
            9'd119: reg_data = 24'h583522;
            9'd120: reg_data = 24'h583622;
            9'd121: reg_data = 24'h583726;
            9'd122: reg_data = 24'h583844;
            9'd123: reg_data = 24'h583924;
            9'd124: reg_data = 24'h583A26;
            9'd125: reg_data = 24'h583B28;
            9'd126: reg_data = 24'h583C42;
            9'd127: reg_data = 24'h583DCE; // lenc BR offset // AWB
            // Automatic white balance
            9'd128: reg_data = 24'h5180FF; // AWB B block
            9'd129: reg_data = 24'h5181F2; // AWB control
            9'd130: reg_data = 24'h518200; // [7:4] max local counter, [3:0] max fast counter
            9'd131: reg_data = 24'h518314; // AWB advanced
            9'd132: reg_data = 24'h518425;
            9'd133: reg_data = 24'h518524;
            9'd134: reg_data = 24'h518609;
            9'd135: reg_data = 24'h518709;
            9'd136: reg_data = 24'h518809;
            9'd137: reg_data = 24'h518975;
            9'd138: reg_data = 24'h518A54;
            9'd139: reg_data = 24'h518BE0;
            9'd140: reg_data = 24'h518CB2;
            9'd141: reg_data = 24'h518D42;
            9'd142: reg_data = 24'h518E3D;
            9'd143: reg_data = 24'h518F56;
            9'd144: reg_data = 24'h519046;
            9'd145: reg_data = 24'h5191F8; // AWB top limit
            9'd146: reg_data = 24'h519204; // AWB bottom limit
            9'd147: reg_data = 24'h519370; // red limit
            9'd148: reg_data = 24'h5194F0; // green limit
            9'd149: reg_data = 24'h5195F0; // blue limit
            9'd150: reg_data = 24'h519603; // AWB control
            9'd151: reg_data = 24'h519701; // local limit
            9'd152: reg_data = 24'h519804;
            9'd153: reg_data = 24'h519912;
            9'd154: reg_data = 24'h519A04;
            9'd155: reg_data = 24'h519B00;
            9'd156: reg_data = 24'h519C06;
            9'd157: reg_data = 24'h519D82;
            9'd158: reg_data = 24'h519E38; // AWB control // Gamma
            // Gamma
            9'd159: reg_data = 24'h548001; // Gamma bias plus on, bit[0]
            9'd160: reg_data = 24'h548108;
            9'd161: reg_data = 24'h548214;
            9'd162: reg_data = 24'h548328;
            9'd163: reg_data = 24'h548451;
            9'd164: reg_data = 24'h548565;
            9'd165: reg_data = 24'h548671;
            9'd166: reg_data = 24'h54877D;
            9'd167: reg_data = 24'h548887;
            9'd168: reg_data = 24'h548991;
            9'd169: reg_data = 24'h548A9A;
            9'd170: reg_data = 24'h548BAA;
            9'd171: reg_data = 24'h548CB8;
            9'd172: reg_data = 24'h548DCD;
            9'd173: reg_data = 24'h548EDD;
            9'd174: reg_data = 24'h548FEA;
            9'd175: reg_data = 24'h54901D; // color matrix
            // Color matrix
            9'd176: reg_data = 24'h53811E; // CMX1 for Y
            9'd177: reg_data = 24'h53825B; // CMX2 for Y
            9'd178: reg_data = 24'h538308; // CMX3 for Y
            9'd179: reg_data = 24'h53840A; // CMX4 for U
            9'd180: reg_data = 24'h53857E; // CMX5 for U
            9'd181: reg_data = 24'h538688; // CMX6 for U
            9'd182: reg_data = 24'h53877C; // CMX7 for V
            9'd183: reg_data = 24'h53886C; // CMX8 for V
            9'd184: reg_data = 24'h538910; // CMX9 for V
            9'd185: reg_data = 24'h538A01; // sign[9]
            9'd186: reg_data = 24'h538B98; // sign[8:1] // UV adjust   UV
            // UV adjustment
            9'd187: reg_data = 24'h558006; // saturation on, bit[1]
            9'd188: reg_data = 24'h558340;
            9'd189: reg_data = 24'h558410;
            9'd190: reg_data = 24'h558910;
            9'd191: reg_data = 24'h558A00;
            9'd192: reg_data = 24'h558BF8;
            9'd193: reg_data = 24'h501D40; // enable manual offset of contrast// CIP
            // Sharpening and denoising
            9'd194: reg_data = 24'h530008; // CIP sharpen MT threshold 1
            9'd195: reg_data = 24'h530130; // CIP sharpen MT threshold 2
            9'd196: reg_data = 24'h530210; // CIP sharpen MT offset 1
            9'd197: reg_data = 24'h530300; // CIP sharpen MT offset 2
            9'd198: reg_data = 24'h530408; // CIP DNS threshold 1
            9'd199: reg_data = 24'h530530; // CIP DNS threshold 2
            9'd200: reg_data = 24'h530608; // CIP DNS offset 1
            9'd201: reg_data = 24'h530716; // CIP DNS offset 2
            9'd202: reg_data = 24'h530908; // CIP sharpen TH threshold 1
            9'd203: reg_data = 24'h530A30; // CIP sharpen TH threshold 2
            9'd204: reg_data = 24'h530B04; // CIP sharpen TH offset 1
            9'd205: reg_data = 24'h530C06; // CIP sharpen TH offset 2
            9'd206: reg_data = 24'h502500;
            9'd207: reg_data = 24'h300802; // Wake up from standby
            // VGA mode and timing
            9'd208: reg_data = 24'h303511; // PLL configuration
            9'd209: reg_data = 24'h303646; // PLL multiplier
            9'd210: reg_data = 24'h3C0708; // light meter 1 threshold [7:0]
            9'd211: reg_data = 24'h382047; // Preserve tested flip configuration
            9'd212: reg_data = 24'h382106; // Preserve tested mirror configuration
            9'd213: reg_data = 24'h381431; // X INC
            9'd214: reg_data = 24'h381531; // Y INC
            9'd215: reg_data = 24'h380000; // HS: X address start high byte
            9'd216: reg_data = 24'h380100; // HS: X address start low byte
            9'd217: reg_data = 24'h380200; // VS: Y address start high byte
            9'd218: reg_data = 24'h380304; // VS: Y address start high byte
            9'd219: reg_data = 24'h38040A; // HW (HE)
            9'd220: reg_data = 24'h38053F; // HW (HE)
            9'd221: reg_data = 24'h380607; // VH (VE)
            9'd222: reg_data = 24'h38079B; // VH (VE)
            9'd223: reg_data = 24'h380802; // Output width high byte (640 = 0x0280)
            9'd224: reg_data = 24'h380980; // Output width low byte
            9'd225: reg_data = 24'h380A01; // Output height high byte (480 = 0x01E0)
            9'd226: reg_data = 24'h380BE0; // Output height low byte
            9'd227: reg_data = 24'h380C07; // HTS            //Total horizontal size 1896 07 68
            9'd228: reg_data = 24'h380D68; // HTS
            9'd229: reg_data = 24'h380E03; // VTS            //total vertical size 984  03 d8
            9'd230: reg_data = 24'h380FD8; // VTS
            9'd231: reg_data = 24'h381306; // Timing Voffset 06
            9'd232: reg_data = 24'h361800;
            9'd233: reg_data = 24'h361229;
            9'd234: reg_data = 24'h370952;
            9'd235: reg_data = 24'h370C03;
            9'd236: reg_data = 24'h3A0217; // 60Hz max exposure, night mode 5fps
            9'd237: reg_data = 24'h3A0310; // 60Hz max exposure // banding filters are calculated automatically in camera driver
            9'd238: reg_data = 24'h3A1417; // 50Hz max exposure, night mode 5fps
            9'd239: reg_data = 24'h3A1510; // 50Hz max exposure
            9'd240: reg_data = 24'h400402; // BLC 2 lines
            9'd241: reg_data = 24'h30021C; // reset JFIFO, SFIFO, JPEG
            9'd242: reg_data = 24'h3006C3; // disable clock of JPEG2x, JPEG
            9'd243: reg_data = 24'h471303; // JPEG mode 3
            9'd244: reg_data = 24'h440704; // Quantization scale
            9'd245: reg_data = 24'h460B35;
            9'd246: reg_data = 24'h460C22;
            9'd247: reg_data = 24'h483722; // Preserve original 0x4837 setting
            9'd248: reg_data = 24'h382402; // PCLK manual divider
            9'd249: reg_data = 24'h5001A3; // SDE on, scale on, UV average off, color matrix on, AWB on
            9'd250: reg_data = 24'h350300; // AEC/AGC on
            default: reg_data = 24'h000000;
        endcase
    end

endmodule
