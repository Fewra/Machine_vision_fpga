# FPGA-Based Computer Vision

## Project Overview

A computer vision project developed as part of the Computer Vision course using a Xilinx Artix-7 FPGA.

The main objective of the project is to capture images from the OV5640 camera, perform image processing on the FPGA, and display the results on a monitor via the VGA interface.

## Image Processing Algorithm



## Hardware Platform

| Parameter | Value |
|---|---|
| FPGA | Xilinx Artix-7 XC7A200T |
| FPGA Package | FBG484 |
| Speed Grade | -1 |
| Core Board | QMTECH XC7A200T Core Board |
| Expansion Board | QMTECH_DB_FPGA_V02 |
| System Clock Frequency | 50 MHz |
| Camera Module | ALINX AN5640 |
| Image Sensor | OmniVision OV5640 |
| Camera Interface | DVP (8-bit), SCCB |
| Video Output Interface | VGA (RGB565) |
| Image Resolution | 640x480 |

## Development Tools

- **Design Software:** AMD Xilinx Vivado
- **Vivado Version:** 2025.1
- **Hardware Description Languages:** VHDL, Verilog, systemverilog
- **Constraints Language:** Tcl (XDC)

## Project Structure

```text
.
├── constraints/
├── docs/
├── hdl/
├── ip/
├── vivado/
└── README.md
```

| Directory | Description |
|---|---|
| `constraints/` | FPGA pin assignments and timing constraints (.xdc files). |
| `docs/` | Technical documentation, board schematics, and component datasheets. |
| `hdl/` | Hardware description source files written in VHDL and Verilog. |
| `ip/` | Vivado IP core configuration files (.xci). |
| `vivado/` | Vivado project files, synthesis and implementation results. |
| `README.md` | General project information and documentation. |

## References

- [YJ-Guan — Xilinx-NEXYS4_DDR-Drives-OV5640](https://github.com/YJ-Guan/Xilinx-NEXYS4_DDR-Drives-OV5640) — reference implementation for the OV5640 camera configuration interface.
- ALINX AN5640 User Manual.
- OmniVision OV5640 Datasheet.
- QMTECH Core Board Schematic.
- QMTECH Child Board Schematic.

## Author

- **Name:** Podgornyy Dmitry
- **University:** ITMO
- **Academic Group:** E4160
- **Year:** 2026
