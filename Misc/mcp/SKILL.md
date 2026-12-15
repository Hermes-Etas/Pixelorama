---
name: pixelorama-mcp
description: Create, edit, and animate pixel art directly in Pixelorama using its MCP tools. Use whenever the user asks to draw, design, refine, or animate sprites, tiles, or pixel art in Pixelorama.
---

# Pixelorama MCP Pixel Art Workflow

Draw directly in Pixelorama using MCP tools in iterative, visually verified passes.

## Core Rules

1. **NEVER draft sprites as ASCII grids or rows/columns of letters.** Do not write out character matrices in text or try to translate a full canvas pixel-by-pixel into one giant `set_pixels` call. Start drawing in Pixelorama immediately.
2. **Use geometric primitives first, `set_pixels` last.** Block out silhouettes and major forms with `draw_rect`, `draw_ellipse`, `draw_line`, and `flood_fill`. Reserve `set_pixels` for small, targeted 1-pixel details (eyes, rivets, highlights, dithering, outline corners).
3. **Work in named layers.** Separate major elements onto layers (`add_layer`, `set_layer_properties`) so you can adjust or clear one part without damaging the rest.
4. **Visually inspect with `render_frame` at every stage.** After blocking out shapes, after shading, and after adding details, call `render_frame` to see the actual PNG. Critique proportions, silhouette, symmetry, and contrast, then refine.
5. **Every drawing call is undoable.** If a shape lands in the wrong place or looks off, call `undo` immediately instead of manually painting over it.

## Standard Workflow

### 1. Setup Canvas & Palette
- Check the active canvas with `get_project_info`, or start fresh with `create_project`:
  - Icons / tiny items: `16×16`
  - Characters / robots / creatures: `32×32`
  - Detailed sprites / portraits / scenes: `48×48` or `64×64`
- Pick a cohesive, limited palette (6–16 hex colors) and save it with `create_palette`:
  - 1 dark outline color (tinted dark navy/charcoal, e.g. `#1b1f2a`, rather than pure `#000000`)
  - 2–3 ramps per material (shadow, midtone, highlight)
  - 1–2 bright accent colors (visor glow, lights, eyes)

### 2. Block Out the Silhouette (`Base` Layer)
- Rename layer 0 (`set_layer_properties`) to `Base` (or keep layer 0 as `Background` and add `Base` above it).
- Draw the big forms first using `draw_rect`, `draw_ellipse`, and `draw_line` with `filled: true`:
  - Keep left/right symmetry exact using canvas center (`cx = width / 2`).
  - Leave 2–4 px margin around the edges of the canvas.
- Call `render_frame` and verify the silhouette reads clearly at a glance.

### 3. Add Shading & Depth (`Shading` Layer)
- Add a layer above `Base` (`add_layer`, `name: "Shading"`).
- Pick one consistent light source (usually top-left).
- Use `draw_rect` / `draw_line` to place shadow bands along bottom/right edges and highlight strips along top/left edges.
- Call `render_frame` to check contrast and form.

### 4. Add Details & Accents (`Details` Layer)
- Add a `Details` layer (`add_layer`, `name: "Details"`).
- Add visors, eyes, panels, joints, glowing accents, and 1-pixel specular glints using `draw_rect`, `draw_line`, and small `set_pixels` batches.
- Add crisp outlines where needed (`draw_rect` with `filled: false` or targeted `set_pixels`).
- Call `render_frame` to verify the final look.

### 5. Animate (Optional)
- Add frames with `add_frame` and adjust timing with `set_frame_duration`.
- Switch active cels with `select_cel` (or pass explicit `frame` and `layer` indices to drawing tools).
- For simple idle animations (2–4 frames), shift the torso/head by 1 px vertically, blink eyes, or pulse an accent color.

### 6. Save & Export
- Save the editable project with `save_project` (`.pxo`).
- Export a crisp preview PNG with `export_image` (use `scale: 4` or `scale: 8` for clean nearest-neighbor upscaling).

## Example Pattern: 32×32 Robot (No ASCII Grids!)

Instead of plotting 1,024 characters, build a 32×32 robot in a handful of clean tool calls:

1. `create_project(name="robot", width=32, height=32)`
2. `create_palette(name="RobotSteel", colors=["#1b1f2a", "#3a445c", "#6c7a96", "#a8b5cc", "#e0e8f5", "#22d3ee", "#f97316"])`
3. Layer 0 (`Base`):
   - Head: `draw_rect(x=10, y=5, width=12, height=9, color="#6c7a96", filled=true)`
   - Antenna: `draw_line(x0=16, y0=2, x1=16, y1=4, color="#a8b5cc")` + tip pixel `#f97316`
   - Torso: `draw_rect(x=9, y=15, width=14, height=9, color="#3a445c", filled=true)`
   - Arms: `draw_rect(x=6, y=16, width=3, height=7, color="#6c7a96")` and `draw_rect(x=23, y=16, width=3, height=7, color="#6c7a96")`
   - Legs: `draw_rect(x=10, y=24, width=4, height=5, color="#3a445c")` and `draw_rect(x=18, y=24, width=4, height=5, color="#3a445c")`
4. `render_frame()` → inspect silhouette and proportions.
5. `add_layer(name="Details")`:
   - Visor: `draw_rect(x=12, y=8, width=8, height=3, color="#1b1f2a", filled=true)`
   - Glowing eyes: `set_pixels(pixels=[{"x": 13, "y": 9, "color": "#22d3ee"}, {"x": 14, "y": 9, "color": "#22d3ee"}, {"x": 17, "y": 9, "color": "#22d3ee"}, {"x": 18, "y": 9, "color": "#22d3ee"}])`
   - Chest core: `draw_rect(x=14, y=17, width=4, height=4, color="#22d3ee", filled=true)`
   - Top-left highlights & outlines with `draw_line` / `set_pixels`.
6. `render_frame()` → inspect and refine until crisp.

## Tool Quick Reference

- **Inspect**: `get_project_info`, `render_frame`, `get_cel_image`, `get_pixel`, `list_projects`, `list_palettes`, `get_palette`
- **Structure**: `create_project`, `switch_project`, `resize_canvas`, `add_layer`, `remove_layer`, `set_layer_properties`, `add_frame`, `remove_frame`, `set_frame_duration`, `select_cel`
- **Draw**: `draw_rect`, `draw_ellipse`, `draw_line`, `flood_fill`, `set_pixels`, `clear_cel`, `set_cel_image`
- **Colors & Selection**: `create_palette`, `set_active_colors`, `select_rect`, `clear_selection`
- **History & Files**: `undo`, `redo`, `open_file`, `save_project`, `export_image`
