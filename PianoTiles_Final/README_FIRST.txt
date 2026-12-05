PIANO TILES - ECE241 MILESTONE 1 STARTER (UNTESTED ON HARDWARE)
=============================================================
Built from your course DE1-SoC animate starter project (vga_adapter unchanged).

WHAT IT IMPLEMENTS
- Displays a 640x480 / 9-bit solid-lane purple scrapbook background from MIF.
- Draws an 80x120 lavender tile with a white rim.
- Animates one tile downward; changes lane each time it reaches the hit line.
- Decodes PS/2 A S D F press events, ignores F0 release codes.
- Scores correct presses near the hit line; score shows in HEX0/HEX1.
- KEY0 is active-low reset. KEY1 is reserved, not yet a working start button.
- LEDR[3:0] remembers most recent A/S/D/F; LEDR[5:4] shows current lane.
- LEDR[9] lights after the first successful hit.

TOMORROW IN FPGA LAB
1. Unzip this archive onto the lab Windows PC (not into Program Files).
2. Open vga_demo.qpf using Quartus Prime.
3. Confirm pins are assigned, all Verilog files included, MIF exists.
4. Compile, then program the FPGA (Tools -> Programmer).
5. VGA monitor should show four solid lanes; one tall tile moves.
6. Connect PS/2 keyboard, press A/S/D/F; check LEDR and score on HEX.
7. If compile fails, FIRST check that the MIF path in vga_demo.v resolves.
8. Save a video/photo of board output and ModelSim waveform screenshots.

TO REPLACE BACKGROUND USING A DIFFERENT CANVA IMAGE
- Export Canva PNG as 640x480 pixels.
- Copy it to assets/canva_gameplay.png.
- In Terminal, from project folder:
    python3 -m pip install Pillow
    python3 tools/png_to_mif.py assets/canva_gameplay.png MIF/piano_tiles_solid_640_9.mif --solid-lanes
- Recompile Quartus after changing MIF.
- The converter flattens only the playable lane interiors to an identical solid
  colour, so erasing the previous tile position will not leave a trail.
- IMPORTANT: please keep graphics and text outside the playable lane interiors
  y=50..375, since the converter intentionally covers pixels there.

MODELSIM TESTS (independent of VGA/IP blocks)
- In ModelSim change to this project folder and run:
   vlog tile_game_core.v testbenches/tb_tile_game_core.v
   vsim -c work.tb_tile_game_core -do "run -all; quit"
   vlog ps2_lane_decoder.v testbenches/tb_ps2_lane_decoder.v
   vsim -c work.tb_ps2_lane_decoder -do "run -all; quit"
- Open the waveform GUI instead of -c if recording screenshots.

KNOWN LIMITATIONS: This is prepared starter code and is not FPGA/Quartus-verified.
No live audio, background switch/menu, multi-tile streams, combos, or actual song
synchronization yet. The design uses a single tile and a four-lane pattern.
The reset routine clears the playable portion of all four lanes, but does not
reload MIF. Do not position tile over the hit line or outside flat-colour zone.

TEAM PRIORITY: first verify the static MIF using course display_mif, then run
this project. If you have trouble, isolate VGA, tile, PS2 one at a time.

WHAT TO EDIT NEXT (AFTER MILESTONE 1)
- tile_game_core.v: tune STEP_CYCLES speed, implement stored song sequence
- tile_renderer.v: rectangle width, height, X positions and border colour
- ps2_lane_decoder.v: keyboard scan codes and release handling
- vga_demo.v: wiring and VGA MIF path

COLOUR / GEOMETRY CONTRACT
- The lanes are SOLID RGB #563477 inside x = 82..191,204..313,326..435,448..557; y = 50..375.
- Tile is 80x120, drawn at left edges x = 97,219,341,463.
- Start y=60, reset when its top exceeds y=250. Hit zone y=222..250.
- Code and MIF must be updated together if you change playable pixel coordinates.

STATUS
Prepared source and basic self-checking testbenches; not yet compiled with Quartus
or run on a physical board in this environment. DESim may need its own VGA adapter.
