# QMTECH XC7A200T-FBG484 core board + QMTECH_DB_FPGA_V02
# Core U2 -> child J2; core U4 -> child J3.
# Camera ALINX AN5640 on JP1, pin 1 to pin 1.
# VGA J7: RGB565, bit 0 = least significant.
# Top-level ports follow top.sv (RGB565, 640x480).
# Load this file before timing.xdc (PROCESSING_ORDER = EARLY).

# System clock: Y1, 50 MHz, bank 14
set_property -dict {PACKAGE_PIN W19 IOSTANDARD LVCMOS33} [get_ports sys_clock]
create_clock -name sys_clock -period 20.000 [get_ports sys_clock]

# OV5640 PCLK: initial design target 60 MHz (actual rate not measured).
create_clock -name cam_pclk -period 16.666 [get_ports pclk]

# Button / LED on daughter board (active low)
set_property -dict {PACKAGE_PIN Y22 IOSTANDARD LVCMOS33} [get_ports rst_n] ;# SW5, J2_IO41, U2.39
set_property -dict {PACKAGE_PIN R18 IOSTANDARD LVCMOS33} [get_ports config_finished] ;# D1, J2_IO40, U2.38

# AN5640 DVP data (JP1, bank 14)
set_property -dict {PACKAGE_PIN AA20 IOSTANDARD LVCMOS33} [get_ports {d[7]}] ;# JP1.9, J2_IO54, U2.52
set_property -dict {PACKAGE_PIN AA21 IOSTANDARD LVCMOS33} [get_ports {d[6]}] ;# JP1.10, J2_IO53, U2.51
set_property -dict {PACKAGE_PIN U17 IOSTANDARD LVCMOS33} [get_ports {d[5]}] ;# JP1.15, J2_IO48, U2.46
set_property -dict {PACKAGE_PIN V19 IOSTANDARD LVCMOS33} [get_ports {d[4]}] ;# JP1.14, J2_IO49, U2.47
set_property -dict {PACKAGE_PIN AA19 IOSTANDARD LVCMOS33} [get_ports {d[3]}] ;# JP1.7, J2_IO56, U2.54
set_property -dict {PACKAGE_PIN AB20 IOSTANDARD LVCMOS33} [get_ports {d[2]}] ;# JP1.8, J2_IO55, U2.53
set_property -dict {PACKAGE_PIN U18 IOSTANDARD LVCMOS33} [get_ports {d[1]}] ;# JP1.16, J2_IO47, U2.45
set_property -dict {PACKAGE_PIN V18 IOSTANDARD LVCMOS33} [get_ports {d[0]}] ;# JP1.13, J2_IO50, U2.48

# Camera sync, clock, SCCB and control
set_property -dict {PACKAGE_PIN Y18 IOSTANDARD LVCMOS33} [get_ports pclk] ;# JP1.5, J2_IO58, U2.56, MRCC N-side
set_property -dict {PACKAGE_PIN Y19 IOSTANDARD LVCMOS33} [get_ports vsync] ;# JP1.6, J2_IO57, U2.55
set_property -dict {PACKAGE_PIN AB22 IOSTANDARD LVCMOS33} [get_ports href] ;# JP1.12, J2_IO51, U2.49
set_property -dict {PACKAGE_PIN AB21 IOSTANDARD LVCMOS33} [get_ports xclk] ;# JP1.11, J2_IO52, U2.50
set_property -dict {PACKAGE_PIN AA18 IOSTANDARD LVCMOS33} [get_ports sioc] ;# JP1.3, J2_IO60, U2.58
set_property -dict {PACKAGE_PIN AB18 IOSTANDARD LVCMOS33} [get_ports siod] ;# JP1.4, J2_IO59, U2.57
set_property -dict {PACKAGE_PIN U20 IOSTANDARD LVCMOS33} [get_ports reset] ;# JP1.17, J2_IO46, U2.44
set_property -dict {PACKAGE_PIN V20 IOSTANDARD LVCMOS33} [get_ports pwdn] ;# JP1.18, J2_IO45, U2.43
# SCCB has external 4.7k pull-ups (R63/R64); no additional pull-up needed.

# VGA synchronization (J7, bank 34)
set_property -dict {PACKAGE_PIN Y1 IOSTANDARD LVCMOS33} [get_ports vga_hsync] ;# J7.13, J3_IO44, U4.42
set_property -dict {PACKAGE_PIN W1 IOSTANDARD LVCMOS33} [get_ports vga_vsync] ;# J7.14, J3_IO43, U4.41

# VGA red (J7.1): effective DAC resistance 500, 1k, 2k, 4k, 8k
set_property -dict {PACKAGE_PIN AB7 IOSTANDARD LVCMOS33} [get_ports {vga_r[4]}] ;# J3_IO57, U4.55
set_property -dict {PACKAGE_PIN AB5 IOSTANDARD LVCMOS33} [get_ports {vga_r[3]}] ;# J3_IO56, U4.54
set_property -dict {PACKAGE_PIN AA8 IOSTANDARD LVCMOS33} [get_ports {vga_r[2]}] ;# J3_IO59, U4.57
set_property -dict {PACKAGE_PIN AB6 IOSTANDARD LVCMOS33} [get_ports {vga_r[1]}] ;# J3_IO58, U4.56
set_property -dict {PACKAGE_PIN AB8 IOSTANDARD LVCMOS33} [get_ports {vga_r[0]}] ;# J3_IO60, U4.58

# VGA green (J7.2): effective DAC resistance 500, 1k, 2k, 4k, 8k, 16k
set_property -dict {PACKAGE_PIN Y3 IOSTANDARD LVCMOS33} [get_ports {vga_g[5]}] ;# J3_IO51, U4.49
set_property -dict {PACKAGE_PIN W4 IOSTANDARD LVCMOS33} [get_ports {vga_g[4]}] ;# J3_IO50, U4.48
set_property -dict {PACKAGE_PIN Y4 IOSTANDARD LVCMOS33} [get_ports {vga_g[3]}] ;# J3_IO53, U4.51
set_property -dict {PACKAGE_PIN AA3 IOSTANDARD LVCMOS33} [get_ports {vga_g[2]}] ;# J3_IO52, U4.50
set_property -dict {PACKAGE_PIN AA4 IOSTANDARD LVCMOS33} [get_ports {vga_g[1]}] ;# J3_IO54, U4.52
set_property -dict {PACKAGE_PIN AA5 IOSTANDARD LVCMOS33} [get_ports {vga_g[0]}] ;# J3_IO55, U4.53

# VGA blue (J7.3): effective DAC resistance 500, 1k, 2k, 4k, 8k
set_property -dict {PACKAGE_PIN AB1 IOSTANDARD LVCMOS33} [get_ports {vga_b[4]}] ;# J3_IO46, U4.44
set_property -dict {PACKAGE_PIN AA1 IOSTANDARD LVCMOS33} [get_ports {vga_b[3]}] ;# J3_IO45, U4.43
set_property -dict {PACKAGE_PIN AB2 IOSTANDARD LVCMOS33} [get_ports {vga_b[2]}] ;# J3_IO48, U4.46
set_property -dict {PACKAGE_PIN AB3 IOSTANDARD LVCMOS33} [get_ports {vga_b[1]}] ;# J3_IO47, U4.45
set_property -dict {PACKAGE_PIN V4 IOSTANDARD LVCMOS33} [get_ports {vga_b[0]}] ;# J3_IO49, U4.47


# Timing constraints for top.sv, reg_config.v and the generated IP cores.

# MMCM outputs are derived by Vivado / Clocking Wizard.
# Do not create independent primary clocks for clk_sys, clk_cam or clk_pix.

# SCCB controller clock: 25 MHz / (2 * 1250) = 10 kHz.
# The synthesized register name is expected to be clock_20k_reg.
# Verify its C/Q pins in the synthesized netlist if Vivado reports no match.
create_generated_clock -name sccb_clk \
    -source [get_pins u_reg_config/clock_20k_reg/C] \
    -divide_by 2500 [get_pins u_reg_config/clock_20k_reg/Q]

# XCLK is forwarded to the camera through the ODDR in top.sv.
# This does not imply a known phase relationship with returned PCLK.
create_generated_clock -name cam_xclk \
    -source [get_pins u_xclk/C] \
    -divide_by 1 [get_ports xclk]

# External camera clock and internal MMCM-derived clocks are asynchronous.
# Valid for the current design: independent-clock BRAM, synchronized reset,
# and a two-flop synchronizer for first_frame_written.
# Review CDC again if new cross-domain signals are added.
set_clock_groups -name camera_async -asynchronous \
    -group [get_clocks -include_generated_clocks cam_pclk] \
    -group [get_clocks -include_generated_clocks -of_objects [get_ports sys_clock]]

# External pushbutton is an asynchronous reset source.
# Reset release is synchronized by cv_reset_sync in each destination domain.
set_false_path -from [get_ports rst_n]

# PCLK is wired to Y18 (IO_L12N_T1_MRCC_14) on this fixed board.
# Keep the routing exception from the previously working project.
# This is a placement/routing exception, not a timing exception.
# If the net is renamed, use the actual IBUF-to-BUFG net from the DRC.
set_property CLOCK_DEDICATED_ROUTE FALSE [get_nets pclk_IBUF]

# SCCB unexpandable clock relationships
set_clock_groups -name sccb_async -asynchronous \
    -group [get_clocks sccb_clk] \
    -group [get_clocks {
        clk_cam_o_clk_wiz_0
        clk_sys_o_clk_wiz_0
    }]