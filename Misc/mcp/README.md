# Pixelorama MCP (Model Context Protocol) Interface

Pixelorama includes a built-in **Model Context Protocol (MCP)** Streamable HTTP server (`src/Autoload/MCPServer.gd`) that lets AI assistants inspect and edit pixel art projects, layers, frames, cels, palettes, selections, and exports in real time.

All mutating operations run on Godot's main thread and integrate with Pixelorama's `UndoRedo` history (`Ctrl+Z` / `Ctrl+Y`).

## Starting the MCP Server

### Via Preferences UI
Open **Edit → Preferences → MCP** to:
- Toggle **Enable MCP server** on or off (starts/stops immediately, persisted across restarts)
- Configure **Host** (default `127.0.0.1`) and **Port** (default `3847`)
- View live server status, copy the endpoint URL, or restart the server

### Via CLI
Launch Pixelorama with `--mcp` (optionally setting `--mcp-port` and `--mcp-host`):

```bash
pixelorama -- --mcp
pixelorama -- --mcp-port 3847 --mcp-host 127.0.0.1
```

Headless mode is also supported:
```bash
pixelorama --headless -- --mcp
```

### Via Config (`cache.ini`)
Under `[preferences]` in Pixelorama's config cache:
```ini
mcp_enabled=true
mcp_host="127.0.0.1"
mcp_port=3847
```

Once running, the server listens on `http://127.0.0.1:3847/mcp` (and `GET /health` returns server status).

## Connecting MCP Clients

### Streamable HTTP Clients
Point your MCP client directly at:
```
http://127.0.0.1:3847/mcp
```

### stdio Clients (Claude Desktop, Cursor, etc.)
Use the included zero-dependency Python 3 bridge (`Misc/mcp/pixelorama_mcp_bridge.py`):

```json
{
  "mcpServers": {
    "pixelorama": {
      "command": "python3",
      "args": [
        "/path/to/Pixelorama/Misc/mcp/pixelorama_mcp_bridge.py",
        "--url",
        "http://127.0.0.1:3847/mcp"
      ]
    }
  }
}
```

## Available Tools (33)

- **Projects**: `get_project_info`, `list_projects`, `switch_project`, `create_project`, `resize_canvas`, `open_file`, `save_project`
- **Layers & Frames**: `add_layer`, `remove_layer`, `set_layer_properties`, `add_frame`, `remove_frame`, `set_frame_duration`, `select_cel`
- **Drawing & Pixels**: `get_pixel`, `set_pixels`, `draw_line`, `draw_rect`, `draw_ellipse`, `flood_fill`, `clear_cel`, `get_cel_image`, `set_cel_image`, `render_frame`
- **Palettes & Colors**: `list_palettes`, `get_palette`, `create_palette`, `set_active_colors`
- **Selection, History & Export**: `select_rect`, `clear_selection`, `undo`, `redo`, `export_image`

## Available Resources (4)

- `pixelorama://project/current` — Active project metadata, layers, frames, and animation tags (JSON)
- `pixelorama://project/current/frame` — Blended PNG image of the active frame (`image/png`)
- `pixelorama://palette/current` — Active palette colors (JSON)
- `pixelorama://projects` — Open project tabs summary (JSON)

## Agent Skill (`SKILL.md`)

An agent skill file is included at [`Misc/mcp/SKILL.md`](SKILL.md) (and bundled in Linux builds under `mcp/SKILL.md`). Install it in your AI coding assistant's skills directory (e.g., `~/.claude/skills/pixelorama-mcp/SKILL.md`, `.cursor/skills/pixelorama-mcp/SKILL.md`, or Antigravity Customizations → Skills) so models draw directly using Pixelorama's layered primitives and `render_frame` visual feedback loops instead of drafting ASCII grids.
