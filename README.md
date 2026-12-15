# FPGA-Based Computer Vision

## Project Overview

A computer vision project developed as part of the Computer Vision course using a Xilinx Artix-7 FPGA.

The main objective of the project is to capture images from the OV5640 camera, perform image processing on the FPGA, and display the results on a monitor via the VGA interface.

## Image Processing Algorithm

The implemented algorithm performs real-time detection and tracking of a blue object based on color segmentation.

The processing pipeline includes:

- RGB565 color thresholding and binary mask generation.
- Object area calculation and minimum area filtering.
- Spatial moment accumulation and centroid calculation.
- Object centroid visualization using a green crosshair.

All image processing operations are performed directly on the FPGA. A push button allows switching between the original image and the binary mask, with the crosshair displayed in both modes.

The centroid is calculated for each captured frame and visualized in the subsequent frame.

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
- **Hardware Description Languages:** VHDL, Verilog, SystemVerilog
- **Constraints Language:** Tcl (XDC)
- **Algorithm Prototyping:** MATLAB

## Project Structure

```text
.
├── constraints/
├── docs/
├── hdl/
├── ip/
├── ref_model_matlab/
├── vivado/
└── README.md
```

| Directory | Description |
|---|---|
| `constraints/` | FPGA pin assignments and timing constraints (.xdc files). |
| `docs/` | Technical documentation, board schematics, and component datasheets. |
| `hdl/` | Hardware description source files written in VHDL, Verilog and SystemVerilog. |
| `ip/` | Vivado IP core configuration files (.xci). |
| `ref_model_matlab/` | Matlab reference model |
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
