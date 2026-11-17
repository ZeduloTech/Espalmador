# GF180MCU 3.3V Self-Biased Power-On Reset (POR)

## Project Overview

This repository contains a modified version of the GF180MCU 3.3V self-biased Power-On Reset (POR) design originally developed by Tim Edwards.

The design has been adapted to meet the intended tapeout specifications, with particular attention to power routing and physical-design integration through LibreLane.

## Original Design and Attribution

The original design is available in Tim Edwards' open-source repository:

**Original repository:**  
https://github.com/RTimothyEdwards/gf180mcu_ocd_ip__por

This repository builds upon the original implementation. The original authorship and applicable licensing terms are retained. The modifications documented here are separate contributions made for the intended LibreLane integration requirements.

## Modifications

The following physical-design modifications have been made:

### 1. Power Routing Layer

The power routing was changed from **Metal 1 (M1) to Metal 4 (M4)** to satisfy the intended LibreLane integration specifications.

### 2. Power Rail Orientation

The power rails, which were originally routed horizontally, were reoriented vertically.

This modification is intended to simplify power connectivity and improve integration with the LibreLane physical-design flow.

### 3. Tapeout and Integration Adaptations

The design files have been updated to reflect these modifications and support the intended tapeout and physical-design integration requirements.

## Repository Contents

| Directory | Description |
|---|---|
| `doc/` | Design documentation |
| `gds/` | GDSII layout and associated extraction files |
| `lef/` | LEF abstract and associated layout files |
| `magic/` | Magic layout files, including the design hierarchy and primitive cells |
| `netlist/layout/` | Layout-derived SPICE netlist |
| `netlist/schematic/` | Schematic SPICE netlist |
| `validate/` | DRC/LVS validation scripts and associated reports |
| `verilog/` | Verilog representation of the design |
| `xschem/` | Xschem schematics, symbols and supporting scripts |

## Design and Integration

The repository provides the design collateral required for further evaluation and physical-design integration.

The layout, LEF, GDSII, netlists and validation files are included to support inspection and integration into the intended LibreLane-based flow.

Any additional integration-specific configuration should be maintained alongside the corresponding design files.

## Licensing

This work is derived from the original open-source project by Tim Edwards. Refer to the accompanying `LICENSE` file for the applicable licensing terms.

All original copyright and attribution notices must be retained.

## Acknowledgements

Special acknowledgement to Tim Edwards for the original open-source GF180MCU POR implementation.

The modifications in this repository were made to adapt the design's power routing and physical-design integration to the intended LibraLane integration specifications.
