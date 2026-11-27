# FEDIC Group 1 — FPGA CNN

Tutorial 2 implementation of signed integer MNIST inference in SystemVerilog,
using the Digilent Basys3 (Artix-7 xc7a35tcpg236-1). The project follows the
Group 1 architecture, not the later camera-integration tutorial.

## Architecture

| Stage | Group 1 implementation |
| --- | --- |
| Input | 28 × 28 signed 8-bit pixels |
| Sliding window | Two 28-pixel line buffers, 3 × 3 window |
| Convolution | One shared signed 8 × 8 multiplier; 72 MAC cycles per window, eight 32-bit results |
| Activation | ReLU, no bias |
| Pooling | One previous ReLU row per channel; 2 × 2 max pooling; four channels per valid cycle |
| Fully connected | Four input features × ten classes, 40 multiplication lanes, ten 40-bit accumulators |
| Output | Ten-bit one-hot argmax and done |

The network uses no convolution padding and stride 1; the max-pool stride is 2.
The Python notebook was supplied with the course; the existing trained weights
and exported golden data are included for reproducible hardware verification.

## Files

```
rtl/cnn/    Six RTL modules, including the top-level controller
tb/         Five unit testbenches and the full CNN testbench
export/     Packed weights, ten images and Python golden scores
python/     Provided CNN tutorial notebook
docs/       Editable architecture diagram (.drawio)
results/    Captured behavioral simulation and synthesis reports
```

## Reproduce in Vivado 2025.2

1. Create an RTL project named `CNN` in the repository root, with **Create project subdirectory** checked. Select the Basys3 board or part xc7a35tcpg236-1.
2. Add all six files in `rtl/cnn/` as Design Sources, along with `export/weights_cv.mem` and `export/weights_fc.mem` as memory initialization files. Set `cnn_top` as design top. Keep the source files in their existing directories.
3. Add all six `tb/*.sv` files as Simulation Sources, not design sources.
4. Set each unit testbench as simulation top and run Behavioral Simulation. Close the previous simulation before switching tops.
5. Set `tb_cnn_export` as simulation top. Run Behavioral Simulation, then enter `run all` once if the simulation has not finished. The testbench's relative export path assumes the project resides inside `CNN/` as described above. It writes `hardware_output.txt` to the repository root.

The repository testbench changes only the local export/output paths from the
verified implementation to make the layout portable; the RTL is unchanged.

## Verified results

- 676 valid windows; eight filters produced correct results in 72 MAC cycles.
- 1,352 pooled features per image, four per valid pool group.
- All ten images and all 100 FC accumulator scores matched the Python reference.
- 53,621 processing cycles per image. At a simulated 25 MHz, this is 2.14484 ms/image.
- Synthesis completed without errors or critical warnings: 18,438 LUTs,
  8,052 flip-flops, 80 DSP blocks, 0 block RAM tiles.

See `results/full_simulation.log` and `results/group1_utilization.rpt`.
The standalone CNN has not yet been physically programmed or timing-closed.

Open `docs/FEDIC_Group1_CNN_Explained.drawio` in diagrams.net or VS Code with
Draw.io Integration to study the full hardware data path.
