# FPGA 3D Maze Raycaster

> A real-time 3D maze game for FPGA that renders a VGA image through a hardware-oriented raycasting pipeline.
>
> **Focus:** meeting a strict per-frame timing budget while reducing arithmetic and memory cost through fixed-point representation, LUTs, bit shifts, and frame scheduling.

## Overview

This project implements a first-person 3D maze renderer on an FPGA. Rather than aiming for visual realism, the main goal was to turn a software-style raycasting algorithm into a deterministic RTL architecture that completes every frame within the available VGA blanking interval.

The project began with a practical question: *can the expensive operations in a 3D renderer be reformulated into hardware-friendly operations?* The resulting design replaces runtime trigonometry and division with lookup tables, uses fixed-point arithmetic, and schedules ray traversal before active video begins.

## Demo

A demo video is not included in this repository because of file-size limits. Add a YouTube link, GitHub Release asset, or a short GIF here if one becomes available.

<!--
![Demo](docs/demo.gif)
[Watch the demo](https://...)
-->

## Target Platform

- **FPGA board:** Digilent Nexys A7-100T
- **Display output:** VGA, $640 \times 480$
- **Pixel clock:** $25\,\text{MHz}$
- **Input:** FPGA board switches/buttons
- **Implementation:** Verilog RTL

## What I Built

- A first-person maze renderer based on **DDA (Digital Differential Analyzer) raycasting**
- A $16 \times 16$ maze map stored as a **single dual-port BRAM**
- A 160-ray rendering pipeline, where each ray occupies 4 horizontal VGA pixels
- Player movement, collision detection, rotation, goal detection, timer, and seven-segment display control
- A VGA renderer that draws ceiling, floor, walls, side-dependent shading, and a goal tile
- A frame-based architecture that computes ray distances during the vertical blanking period and renders from a line buffer during active video

## Design Challenge: Fixed Frame Budget

In software, raycasting can be expressed naturally with loops, array accesses, floating-point operations, and divisions. On FPGA, however, every operation must fit a finite clock budget and must coexist with VGA scan timing.

For $640 \times 480$ VGA at a $25\,\text{MHz}$ pixel clock:

- One horizontal period contains 800 pixel clocks.
- The vertical sync and back-porch period available after `vsync_tick` contains 35 lines.
- Therefore, the effective raycasting budget is:

$$
(2 + 33) \times 800 = 28{,}000 \text{ clock cycles}
$$

The design computes 160 rays serially. With an estimated worst-case traversal of 32 grid cells and approximately 3 clocks per DDA grid step, the DDA traversal cost is:

$$
160 \times 32 \times 3 = 15{,}360 \text{ clock cycles}
$$

This is about $54.9\%$ of the available budget, leaving margin for LUT latency, ray setup, and control overhead. This calculation made it possible to choose a resource-efficient serial architecture instead of replicating map memories or building a wide parallel ray engine.

## Hardware-Oriented Optimizations

### 1. Fixed-point arithmetic

The datapath avoids floating-point hardware. Position, direction, trigonometric values, and ray distances use fixed-width integer or fixed-point representations appropriate for the required precision.

### 2. Trigonometric and reciprocal LUTs

Runtime `sin`, `cos`, reciprocal, and perspective-height division are replaced by precomputed lookup tables.

- `trig_lut_512.v`: sine/cosine lookup table
- `dda_lut_512.v`: DDA delta-distance lookup table
- `vga_3d_renderer.v`: wall-height LUT approximating $1024 / \text{distance}$

This trades a large combinational arithmetic path for predictable ROM-style accesses.

### 3. 9-bit circular angle representation

A full rotation is quantized into 512 steps. Direction is stored in 9 bits, so keeping the lower 9 bits naturally wraps the angle from 511 back to 0:

```verilog
wire [9:0] raw_angle = (player_dir - 10'd40) + (ray_cnt >> 1);
assign ray_angle = raw_angle[8:0];
```

This uses modular arithmetic, $\mathbb{Z}/512\mathbb{Z}$, rather than explicit wraparound conditionals such as `if (angle < 0)` or `if (angle >= 512)`.

### 4. Shift-based field-of-view mapping

The field of view spans 80 angle steps and uses 160 rays. Each pair of rays therefore shares one angular increment, implemented with:

```verilog
ray_cnt >> 1
```

The shift replaces a division operation and keeps angle generation simple.

### 5. Time-multiplexed map memory

The $16 \times 16$ maze uses 2-bit tile codes:

- `2'b00`: empty space
- `2'b01`: wall
- `2'b10`: goal

Instead of duplicating the map for many rays, the design uses a single dual-port BRAM:

- **Port A:** DDA ray traversal
- **Port B:** collision detection and popup-map rendering

The design first proves that serial traversal fits the blanking budget, then uses that result to save memory resources.

### 6. Frame scheduling and line buffering

Raycasting and VGA rendering are separated:

```text
Vertical blanking interval
    |
    +--> Cast 160 rays with DDA
    |
    +--> Store wall-distance results in ray_line_buffer

Active video interval
    |
    +--> Read ray_line_buffer using pixel_x >> 2
    |
    +--> Render ceiling, wall, floor, shading, and goal color
```

This avoids performing DDA traversal in the pixel path and prevents rendering instability caused by updating ray results during active scanout.

## Architecture

```text
Controls
   |
   v
player_controller -----> collision check -----> maze_bram (Port B)
   |                                              |
   | player position/direction                    |
   v                                              v
raycaster FSM ------------------------------> maze_bram (Port A)
   |                  DDA traversal
   v
ray_line_buffer
   |
   v
vga_3d_renderer <----- vga_sync
   |
   v
VGA RGB / HSYNC / VSYNC
```

### Per-frame flow

1. `vsync_tick` marks the beginning of a new frame computation.
2. `raycaster` sequentially casts 160 DDA rays and stores distance results.
3. During active VGA scanout, the renderer maps each screen x-coordinate to a ray with `pixel_x >> 2`.
4. The renderer looks up the corresponding wall height and generates RGB values for ceiling, wall, floor, and the goal tile.

## RTL Modules

| File | Role |
|---|---|
| `top_3d_raycaster.v` | Top-level integration of VGA, renderer, raycaster, controls, map, and timers |
| `raycaster.v` | FSM-based DDA ray traversal and per-ray distance generation |
| `ray_line_buffer.v` | Stores raycasting results for use during active video |
| `vga_3d_renderer.v` | Converts ray distance into wall height and VGA pixels |
| `vga_sync.v` | VGA timing generation and synchronization signals |
| `maze_bram.v` | Dual-port maze memory |
| `player_controller.v` | Player direction, movement request, and frame-based control state |
| `trig_lut_512.v` | 512-entry trigonometric LUT |
| `dda_lut_512.v` | DDA reciprocal/delta-distance LUT |
| `timer_counter.v` | Game timer logic |
| `seven_segment_controller.v` | Seven-segment display control |
| `Week08_Nexys-A7-100T-Master.xdc` | Nexys A7-100T pin and clock constraints |

## Repository Structure

```text
.
├── README.md
├── src/
│   ├── top_3d_raycaster.v
│   ├── raycaster.v
│   ├── ray_line_buffer.v
│   ├── vga_3d_renderer.v
│   ├── vga_sync.v
│   ├── maze_bram.v
│   ├── player_controller.v
│   ├── trig_lut_512.v
│   ├── dda_lut_512.v
│   ├── timer_counter.v
│   └── seven_segment_controller.v
├── constraints/
│   └── Week08_Nexys-A7-100T-Master.xdc
├── docs/
│   └── report.pdf
└── build/
    └── top_3d_raycaster.bit
```

## Build and Program

This project was developed for the Nexys A7-100T using Vivado.

1. Create a new RTL project targeting the Nexys A7-100T.
2. Add all Verilog files under `src/` as design sources.
3. Add `constraints/Week08_Nexys-A7-100T-Master.xdc` as the constraints file.
4. Set `top_3d_raycaster` as the top module.
5. Run synthesis, implementation, and bitstream generation.
6. Program the FPGA with the generated bitstream.
7. Connect a VGA display and use the assigned board controls to move and rotate the player.

> Note: Before publishing, verify the XDC pin assignments and the exact control mapping against your board setup.

## Key Lessons

- **Real-time FPGA design starts with a timing budget.** The important question was not only whether raycasting could be implemented, but whether every ray could finish before active video began.
- **Serialization can be an optimization.** After validating the cycle budget, a sequential 160-ray engine became a deliberate resource-saving choice, not merely a limitation.
- **Representation determines hardware cost.** Choosing 512 angle steps simultaneously enabled a 9-bit LUT address, natural overflow-based wrapping, and shift-based field-of-view mapping.
- **LUTs and fixed-point arithmetic are architectural tools.** They make the computational path predictable and easier to close in timing.
- **Latency-aware FSM states are necessary.** Explicit wait states for synchronous BRAM and LUT reads are part of correct synchronous hardware design, not wasted cycles.

## Limitations and Future Work

- Improve texture rendering, floor/ceiling effects, and overall game presentation.
- Add a simulation testbench for DDA traversal, player collision, and VGA timing.
- Report synthesis utilization and timing-closure results, including LUT, FF, BRAM, DSP, and slack values.
- Add an automated build flow using Tcl scripts.
- Store a short demonstration video through GitHub Releases or an external video link.
- Explore pipelined or partially parallel raycasting after measuring the current design's resource and timing margins.

## Acknowledgment

This repository is published as a learning and portfolio project. The emphasis is on the architectural reasoning behind real-time FPGA graphics under limited clock and hardware resources.
