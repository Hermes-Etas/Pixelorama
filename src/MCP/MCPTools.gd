class_name MCPTools
extends RefCounted
## Implements MCP tools for inspecting and editing Pixelorama projects.

const MAX_CANVAS_DIM := 16384


func list_tools() -> Array[Dictionary]:
	return [
		_schema(
			"get_project_info",
			"Returns metadata for the current project: size, fps, layers, frames, and tags.",
			{}
		),
		_schema("list_projects", "Lists all currently open project tabs in Pixelorama.", {}),
		_schema(
			"switch_project",
			"Switches the active project tab by index.",
			{"index": {"type": "integer", "description": "0-based tab index of the project."}},
			["index"]
		),
		_schema(
			"create_project",
			"Creates a new Pixelorama project in a new tab.",
			{
				"name": {"type": "string", "description": "Project name (default: untitled)."},
				"width": {"type": "integer", "description": "Canvas width in pixels (1..16384)."},
				"height": {"type": "integer", "description": "Canvas height in pixels (1..16384)."},
				"fill_color":
				{
					"type": "string",
					"description": "Optional hex fill color (e.g. '#00000000', '#ff0000')."
				},
			},
			["width", "height"]
		),
		_schema(
			"resize_canvas",
			"Resizes the active project canvas (undoable).",
			{
				"width": {"type": "integer", "description": "New canvas width in pixels."},
				"height": {"type": "integer", "description": "New canvas height in pixels."},
				"offset_x": {"type": "integer", "description": "Horizontal content offset."},
				"offset_y": {"type": "integer", "description": "Vertical content offset."},
			},
			["width", "height"]
		),
		_schema(
			"open_file",
			"Opens a .pxo project or image file from disk into Pixelorama.",
			{"path": {"type": "string", "description": "Absolute path to the file to open."}},
			["path"]
		),
		_schema(
			"save_project",
			"Saves the current project to a .pxo file on disk.",
			{"path": {"type": "string", "description": "Destination .pxo file path."}},
			["path"]
		),
		_schema(
			"add_layer",
			"Adds a new layer to the current project.",
			{
				"name": {"type": "string", "description": "Optional name for the new layer."},
				"above_layer":
				{
					"type": "integer",
					"description": "0-based layer index to insert above (defaults to current)."
				},
				"type":
				{
					"type": "string",
					"enum": ["pixel", "group"],
					"description": "Layer type: 'pixel' (default) or 'group'."
				},
			}
		),
		_schema(
			"remove_layer",
			"Removes a layer by index from the current project (undoable).",
			{"layer": {"type": "integer", "description": "0-based layer index to remove."}},
			["layer"]
		),
		_schema(
			"set_layer_properties",
			"Updates properties (name, visible, locked, opacity) of a layer.",
			{
				"layer": {"type": "integer", "description": "0-based layer index."},
				"name": {"type": "string", "description": "New layer name."},
				"visible": {"type": "boolean", "description": "Layer visibility."},
				"locked": {"type": "boolean", "description": "Whether the layer is locked."},
				"opacity": {"type": "number", "description": "Layer opacity from 0.0 to 1.0."},
			},
			["layer"]
		),
		_schema(
			"add_frame",
			"Adds a new empty frame to the current project.",
			{
				"after_frame":
				{
					"type": "integer",
					"description": "0-based frame index to insert after (defaults to current)."
				}
			}
		),
		_schema(
			"remove_frame",
			"Removes a frame by index from the current project (undoable).",
			{"frame": {"type": "integer", "description": "0-based frame index to remove."}},
			["frame"]
		),
		_schema(
			"set_frame_duration",
			"Sets the duration multiplier of a frame.",
			{
				"frame": {"type": "integer", "description": "0-based frame index."},
				"duration": {"type": "number", "description": "Frame duration multiplier (> 0)."},
			},
			["frame", "duration"]
		),
		_schema(
			"select_cel",
			"Selects the active frame and layer cel in the current project.",
			{
				"frame": {"type": "integer", "description": "0-based frame index."},
				"layer": {"type": "integer", "description": "0-based layer index."},
			},
			["frame", "layer"]
		),
		_schema(
			"get_pixel",
			"Reads the RGBA hex color of a pixel at (x, y) on a cel or blended frame.",
			{
				"x": {"type": "integer", "description": "X coordinate on canvas."},
				"y": {"type": "integer", "description": "Y coordinate on canvas."},
				"frame": {"type": "integer", "description": "Optional 0-based frame index."},
				"layer":
				{
					"type": "integer",
					"description": "Optional 0-based layer index. Omit if composite=true."
				},
				"composite":
				{
					"type": "boolean",
					"description": "If true, reads from the blended frame instead of a single cel."
				},
			},
			["x", "y"]
		),
		_schema(
			"set_pixels",
			"Sets one or more pixels on a PixelCel in a single undoable operation.",
			{
				"pixels":
				{
					"type": "array",
					"description": "Array of {x, y, color} objects. Color is hex (#RRGGBB[AA]).",
					"items":
					{
						"type": "object",
						"properties":
						{
							"x": {"type": "integer"},
							"y": {"type": "integer"},
							"color": {"type": "string"},
						},
						"required": ["x", "y", "color"],
					},
				},
				"frame": {"type": "integer", "description": "Optional 0-based frame index."},
				"layer": {"type": "integer", "description": "Optional 0-based layer index."},
			},
			["pixels"]
		),
		_schema(
			"draw_line",
			"Draws a pixel-perfect Bresenham line on a PixelCel (undoable).",
			{
				"x0": {"type": "integer", "description": "Start X coordinate."},
				"y0": {"type": "integer", "description": "Start Y coordinate."},
				"x1": {"type": "integer", "description": "End X coordinate."},
				"y1": {"type": "integer", "description": "End Y coordinate."},
				"color": {"type": "string", "description": "Hex color (#RRGGBB or #RRGGBBAA)."},
				"frame": {"type": "integer", "description": "Optional 0-based frame index."},
				"layer": {"type": "integer", "description": "Optional 0-based layer index."},
			},
			["x0", "y0", "x1", "y1", "color"]
		),
		_schema(
			"draw_rect",
			"Draws a rectangle (filled or outline) on a PixelCel (undoable).",
			{
				"x": {"type": "integer", "description": "Top-left X coordinate."},
				"y": {"type": "integer", "description": "Top-left Y coordinate."},
				"width": {"type": "integer", "description": "Rectangle width in pixels."},
				"height": {"type": "integer", "description": "Rectangle height in pixels."},
				"color": {"type": "string", "description": "Hex color (#RRGGBB or #RRGGBBAA)."},
				"filled":
				{"type": "boolean", "description": "Filled if true (default), outline if false."},
				"frame": {"type": "integer", "description": "Optional 0-based frame index."},
				"layer": {"type": "integer", "description": "Optional 0-based layer index."},
			},
			["x", "y", "width", "height", "color"]
		),
		_schema(
			"draw_ellipse",
			"Draws an ellipse (filled or outline) bounded by a rectangle on a PixelCel (undoable).",
			{
				"x": {"type": "integer", "description": "Bounding box top-left X."},
				"y": {"type": "integer", "description": "Bounding box top-left Y."},
				"width": {"type": "integer", "description": "Bounding box width in pixels."},
				"height": {"type": "integer", "description": "Bounding box height in pixels."},
				"color": {"type": "string", "description": "Hex color (#RRGGBB or #RRGGBBAA)."},
				"filled":
				{"type": "boolean", "description": "Filled if true (default), outline if false."},
				"frame": {"type": "integer", "description": "Optional 0-based frame index."},
				"layer": {"type": "integer", "description": "Optional 0-based layer index."},
			},
			["x", "y", "width", "height", "color"]
		),
		_schema(
			"flood_fill",
			"Flood-fills contiguous matching pixels starting at (x, y) on a PixelCel (undoable).",
			{
				"x": {"type": "integer", "description": "Seed X coordinate."},
				"y": {"type": "integer", "description": "Seed Y coordinate."},
				"color":
				{"type": "string", "description": "Fill hex color (#RRGGBB or #RRGGBBAA)."},
				"tolerance":
				{"type": "number", "description": "Color tolerance 0.0..1.0 (default 0)."},
				"frame": {"type": "integer", "description": "Optional 0-based frame index."},
				"layer": {"type": "integer", "description": "Optional 0-based layer index."},
			},
			["x", "y", "color"]
		),
		_schema(
			"clear_cel",
			"Clears all pixels on a PixelCel (undoable).",
			{
				"frame": {"type": "integer", "description": "Optional 0-based frame index."},
				"layer": {"type": "integer", "description": "Optional 0-based layer index."},
			}
		),
		_schema(
			"get_cel_image",
			"Returns a cel's image cropped to canvas size as a base64 PNG image.",
			{
				"frame": {"type": "integer", "description": "Optional 0-based frame index."},
				"layer": {"type": "integer", "description": "Optional 0-based layer index."},
			}
		),
		_schema(
			"set_cel_image",
			"Replaces a PixelCel's image from a base64-encoded PNG (undoable).",
			{
				"png_base64": {"type": "string", "description": "Base64-encoded PNG image bytes."},
				"frame": {"type": "integer", "description": "Optional 0-based frame index."},
				"layer": {"type": "integer", "description": "Optional 0-based layer index."},
			},
			["png_base64"]
		),
		_schema(
			"render_frame",
			"Blends all visible layers of a frame and returns the result as a base64 PNG image.",
			{"frame": {"type": "integer", "description": "Optional 0-based frame index."}}
		),
		_schema("list_palettes", "Lists all available global and project palettes.", {}),
		_schema(
			"get_palette",
			"Returns colors of the named palette (or the currently active palette).",
			{"name": {"type": "string", "description": "Optional palette name."}}
		),
		_schema(
			"create_palette",
			"Creates a new palette from an array of hex colors and selects it.",
			{
				"name": {"type": "string", "description": "Name of the new palette."},
				"colors":
				{
					"type": "array",
					"items": {"type": "string"},
					"description": "Array of hex color strings."
				},
				"is_global":
				{
					"type": "boolean",
					"description":
					"True for a global palette (default), false for a project palette."
				},
			},
			["name", "colors"]
		),
		_schema(
			"set_active_colors",
			"Sets the left and/or right active tool colors in Pixelorama.",
			{
				"left":
				{"type": "string", "description": "Optional hex color for left mouse tool."},
				"right":
				{"type": "string", "description": "Optional hex color for right mouse tool."},
			}
		),
		_schema(
			"select_rect",
			"Selects a rectangular region on the canvas.",
			{
				"x": {"type": "integer", "description": "Selection X coordinate."},
				"y": {"type": "integer", "description": "Selection Y coordinate."},
				"width": {"type": "integer", "description": "Selection width."},
				"height": {"type": "integer", "description": "Selection height."},
				"operation":
				{"type": "integer", "description": "0=add (default), 1=subtract, 2=intersect."},
			},
			["x", "y", "width", "height"]
		),
		_schema("clear_selection", "Clears the current canvas selection.", {}),
		_schema("undo", "Undoes the last action in the current project.", {}),
		_schema("redo", "Redoes the last undone action in the current project.", {}),
		_schema(
			"export_image",
			"Exports a blended frame as PNG, WebP, or JPEG to a file path on disk.",
			{
				"path":
				{
					"type": "string",
					"description": "Destination file path ending in .png, .webp, or .jpg/.jpeg."
				},
				"frame": {"type": "integer", "description": "Optional 0-based frame index."},
				"scale":
				{"type": "integer", "description": "Optional integer scale factor (1..16)."},
			},
			["path"]
		),
	]


func has_tool(tool_name: String) -> bool:
	for tool_def in list_tools():
		if tool_def["name"] == tool_name:
			return true
	return false


func call_tool(tool_name: String, args: Dictionary) -> Dictionary:
	match tool_name:
		"get_project_info":
			return _tool_get_project_info()
		"list_projects":
			return _tool_list_projects()
		"switch_project":
			return _tool_switch_project(args)
		"create_project":
			return _tool_create_project(args)
		"resize_canvas":
			return _tool_resize_canvas(args)
		"open_file":
			return _tool_open_file(args)
		"save_project":
			return _tool_save_project(args)
		"add_layer":
			return _tool_add_layer(args)
		"remove_layer":
			return _tool_remove_layer(args)
		"set_layer_properties":
			return _tool_set_layer_properties(args)
		"add_frame":
			return _tool_add_frame(args)
		"remove_frame":
			return _tool_remove_frame(args)
		"set_frame_duration":
			return _tool_set_frame_duration(args)
		"select_cel":
			return _tool_select_cel(args)
		"get_pixel":
			return _tool_get_pixel(args)
		"set_pixels":
			return _tool_set_pixels(args)
		"draw_line":
			return _tool_draw_line(args)
		"draw_rect":
			return _tool_draw_rect(args)
		"draw_ellipse":
			return _tool_draw_ellipse(args)
		"flood_fill":
			return _tool_flood_fill(args)
		"clear_cel":
			return _tool_clear_cel(args)
		"get_cel_image":
			return _tool_get_cel_image(args)
		"set_cel_image":
			return _tool_set_cel_image(args)
		"render_frame":
			return _tool_render_frame(args)
		"list_palettes":
			return _tool_list_palettes()
		"get_palette":
			return _tool_get_palette(args)
		"create_palette":
			return _tool_create_palette(args)
		"set_active_colors":
			return _tool_set_active_colors(args)
		"select_rect":
			return _tool_select_rect(args)
		"clear_selection":
			return _tool_clear_selection()
		"undo":
			return _tool_undo()
		"redo":
			return _tool_redo()
		"export_image":
			return _tool_export_image(args)
		_:
			return _err("Unknown tool: %s" % tool_name)


# --- Project Tools ---


func _tool_get_project_info() -> Dictionary:
	var project := Global.current_project
	if not is_instance_valid(project):
		return _err("No active project")
	return _ok_json(build_project_summary(project))


func _tool_list_projects() -> Dictionary:
	var items := []
	for i in Global.projects.size():
		var p := Global.projects[i]
		(
			items
			. append(
				{
					"index": i,
					"name": p.name,
					"width": p.size.x,
					"height": p.size.y,
					"frames": p.frames.size(),
					"layers": p.layers.size(),
					"is_current": p == Global.current_project,
				}
			)
		)
	return _ok_json({"projects": items})


func _tool_switch_project(args: Dictionary) -> Dictionary:
	var index := int(args.get("index", -1))
	if index < 0 or index >= Global.projects.size():
		return _err("Project index out of range: %d" % index)
	Global.tabs.current_tab = index
	return _ok_json(build_project_summary(Global.current_project))


func _tool_create_project(args: Dictionary) -> Dictionary:
	var width := int(args.get("width", 64))
	var height := int(args.get("height", 64))
	if width <= 0 or height <= 0 or width > MAX_CANVAS_DIM or height > MAX_CANVAS_DIM:
		return _err("Invalid canvas dimensions: %dx%d" % [width, height])
	var proj_name := str(args.get("name", "untitled"))
	var fill_color := Color.TRANSPARENT
	if args.has("fill_color") and not str(args["fill_color"]).is_empty():
		var parsed := _parse_color(str(args["fill_color"]))
		if parsed == null:
			return _err("Invalid fill_color: %s" % str(args["fill_color"]))
		fill_color = parsed
	var new_proj := ExtensionsApi.project.new_project(
		[], proj_name, Vector2(width, height), fill_color
	)
	Global.tabs.current_tab = Global.projects.find(new_proj)
	return _ok_json(build_project_summary(new_proj))


func _tool_resize_canvas(args: Dictionary) -> Dictionary:
	var project := Global.current_project
	if not is_instance_valid(project):
		return _err("No active project")
	var width := int(args.get("width", 0))
	var height := int(args.get("height", 0))
	if width <= 0 or height <= 0 or width > MAX_CANVAS_DIM or height > MAX_CANVAS_DIM:
		return _err("Invalid canvas dimensions: %dx%d" % [width, height])
	var offset_x := int(args.get("offset_x", 0))
	var offset_y := int(args.get("offset_y", 0))
	DrawingAlgos.resize_canvas(width, height, offset_x, offset_y)
	return _ok_json({"width": project.size.x, "height": project.size.y})


func _tool_open_file(args: Dictionary) -> Dictionary:
	var path := str(args.get("path", ""))
	if path.is_empty() or not FileAccess.file_exists(path):
		return _err("File does not exist: %s" % path)
	OpenSave.handle_loading_file(path)
	return _ok_json(
		{"opened": path, "current_project": build_project_summary(Global.current_project)}
	)


func _tool_save_project(args: Dictionary) -> Dictionary:
	var project := Global.current_project
	if not is_instance_valid(project):
		return _err("No active project")
	var path := str(args.get("path", ""))
	if path.is_empty():
		return _err("Missing destination path")
	var saved := OpenSave.save_pxo_file(path, false, project)
	if not saved:
		return _err("Failed to save project to: %s" % path)
	return _ok_json({"saved": path})


# --- Layer & Frame Tools ---


func _tool_add_layer(args: Dictionary) -> Dictionary:
	var project := Global.current_project
	if not is_instance_valid(project):
		return _err("No active project")
	var above_layer := int(args.get("above_layer", project.current_layer))
	if above_layer < 0 or above_layer >= project.layers.size():
		return _err("Invalid above_layer index: %d" % above_layer)
	var layer_name := str(args.get("name", ""))
	var type_str := str(args.get("type", "pixel")).to_lower()
	var layer_type := Global.LayerTypes.PIXEL
	if type_str == "group":
		layer_type = Global.LayerTypes.GROUP
	ExtensionsApi.project.add_new_layer(above_layer, layer_name, layer_type)
	var new_index := above_layer + 1
	return _ok_json({"index": new_index, "name": project.layers[new_index].name})


func _tool_remove_layer(args: Dictionary) -> Dictionary:
	var project := Global.current_project
	if not is_instance_valid(project):
		return _err("No active project")
	if project.layers.size() <= 1:
		return _err("Cannot remove the only remaining layer")
	var layer_idx := int(args.get("layer", -1))
	if layer_idx < 0 or layer_idx >= project.layers.size():
		return _err("Layer index out of range: %d" % layer_idx)
	var layer_to_remove := project.layers[layer_idx]
	var cels_to_remove: Array[BaseCel] = []
	for frame in project.frames:
		cels_to_remove.append(frame.cels[layer_idx])
	var new_current := clampi(project.current_layer, 0, project.layers.size() - 2)
	project.undo_redo.create_action("Remove Layer (MCP)")
	project.undo_redo.add_do_method(project.remove_layers.bind(PackedInt32Array([layer_idx])))
	project.undo_redo.add_do_method(project.change_cel.bind(-1, new_current))
	project.undo_redo.add_do_method(Global.undo_or_redo.bind(false))
	project.undo_redo.add_undo_method(
		project.add_layers.bind([layer_to_remove], PackedInt32Array([layer_idx]), [cels_to_remove])
	)
	project.undo_redo.add_undo_method(project.change_cel.bind(-1, project.current_layer))
	project.undo_redo.add_undo_method(Global.undo_or_redo.bind(true))
	project.undo_redo.commit_action()
	return _ok_json({"removed_layer": layer_idx, "remaining_layers": project.layers.size()})


func _tool_set_layer_properties(args: Dictionary) -> Dictionary:
	var project := Global.current_project
	if not is_instance_valid(project):
		return _err("No active project")
	var layer_idx := int(args.get("layer", -1))
	if layer_idx < 0 or layer_idx >= project.layers.size():
		return _err("Layer index out of range: %d" % layer_idx)
	var layer := project.layers[layer_idx]
	if args.has("name"):
		layer.name = str(args["name"])
	if args.has("visible"):
		layer.visible = bool(args["visible"])
	if args.has("locked"):
		layer.locked = bool(args["locked"])
	if args.has("opacity"):
		layer.opacity = clampf(float(args["opacity"]), 0.0, 1.0)
	Global.canvas.queue_redraw()
	return _ok_json(_serialize_layer(layer, layer_idx))


func _tool_add_frame(args: Dictionary) -> Dictionary:
	var project := Global.current_project
	if not is_instance_valid(project):
		return _err("No active project")
	var after_frame := int(args.get("after_frame", project.current_frame))
	if after_frame < 0 or after_frame >= project.frames.size():
		return _err("Invalid after_frame index: %d" % after_frame)
	ExtensionsApi.project.add_new_frame(after_frame)
	return _ok_json({"index": after_frame + 1, "frame_count": project.frames.size()})


func _tool_remove_frame(args: Dictionary) -> Dictionary:
	var project := Global.current_project
	if not is_instance_valid(project):
		return _err("No active project")
	if project.frames.size() <= 1:
		return _err("Cannot remove the only remaining frame")
	var frame_idx := int(args.get("frame", -1))
	if frame_idx < 0 or frame_idx >= project.frames.size():
		return _err("Frame index out of range: %d" % frame_idx)
	var frame_to_remove := project.frames[frame_idx]
	var new_current := clampi(project.current_frame, 0, project.frames.size() - 2)
	project.undo_redo.create_action("Remove Frame (MCP)")
	project.undo_redo.add_do_method(project.remove_frames.bind(PackedInt32Array([frame_idx])))
	project.undo_redo.add_do_method(project.change_cel.bind(new_current, -1))
	project.undo_redo.add_do_method(Global.undo_or_redo.bind(false))
	project.undo_redo.add_undo_method(
		project.add_frames.bind([frame_to_remove], PackedInt32Array([frame_idx]))
	)
	project.undo_redo.add_undo_method(project.change_cel.bind(project.current_frame, -1))
	project.undo_redo.add_undo_method(Global.undo_or_redo.bind(true))
	project.undo_redo.commit_action()
	return _ok_json({"removed_frame": frame_idx, "remaining_frames": project.frames.size()})


func _tool_set_frame_duration(args: Dictionary) -> Dictionary:
	var project := Global.current_project
	if not is_instance_valid(project):
		return _err("No active project")
	var frame_idx := int(args.get("frame", -1))
	if frame_idx < 0 or frame_idx >= project.frames.size():
		return _err("Frame index out of range: %d" % frame_idx)
	var duration := float(args.get("duration", 1.0))
	if duration <= 0.0:
		return _err("Duration must be greater than 0")
	project.frames[frame_idx].duration = duration
	return _ok_json({"frame": frame_idx, "duration": duration})


func _tool_select_cel(args: Dictionary) -> Dictionary:
	var project := Global.current_project
	if not is_instance_valid(project):
		return _err("No active project")
	var frame_idx := int(args.get("frame", project.current_frame))
	var layer_idx := int(args.get("layer", project.current_layer))
	if frame_idx < 0 or frame_idx >= project.frames.size():
		return _err("Frame index out of range: %d" % frame_idx)
	if layer_idx < 0 or layer_idx >= project.layers.size():
		return _err("Layer index out of range: %d" % layer_idx)
	ExtensionsApi.project.select_cels([[frame_idx, layer_idx]])
	return _ok_json({"frame": project.current_frame, "layer": project.current_layer})


# --- Drawing & Pixel Tools ---


func _tool_get_pixel(args: Dictionary) -> Dictionary:
	var project := Global.current_project
	if not is_instance_valid(project):
		return _err("No active project")
	var x := int(args.get("x", -1))
	var y := int(args.get("y", -1))
	if x < 0 or y < 0 or x >= project.size.x or y >= project.size.y:
		return _err("Coordinates (%d, %d) out of canvas bounds" % [x, y])
	var frame_idx := int(args.get("frame", project.current_frame))
	if frame_idx < 0 or frame_idx >= project.frames.size():
		return _err("Frame index out of range: %d" % frame_idx)
	var color := Color(0, 0, 0, 0)
	if bool(args.get("composite", false)):
		var img := Image.create_empty(
			project.size.x, project.size.y, false, project.get_image_format()
		)
		DrawingAlgos.blend_layers(img, project.frames[frame_idx], Vector2i.ZERO, project)
		color = img.get_pixel(x, y)
	else:
		var cel_res := _resolve_pixel_cel(project, args)
		if cel_res.has("error"):
			return _err(str(cel_res["error"]))
		var cel: PixelCel = cel_res["cel"]
		color = _read_cel_pixel(cel, Vector2i(x, y))
	return _ok_json(
		{
			"x": x,
			"y": y,
			"hex": "#" + color.to_html(true),
			"r": color.r8,
			"g": color.g8,
			"b": color.b8,
			"a": color.a8,
		}
	)


func _tool_set_pixels(args: Dictionary) -> Dictionary:
	var project := Global.current_project
	if not is_instance_valid(project):
		return _err("No active project")
	var cel_res := _resolve_pixel_cel(project, args)
	if cel_res.has("error"):
		return _err(str(cel_res["error"]))
	var pixels_raw = args.get("pixels", [])
	if typeof(pixels_raw) != TYPE_ARRAY:
		return _err("pixels must be an array")
	var cel: PixelCel = cel_res["cel"]
	var count := 0
	var err_msg := _mutate_cel_undoable(
		project,
		cel,
		"Set Pixels (MCP)",
		func(target_cel: PixelCel) -> String:
			var img := target_cel.get_image()
			for entry in pixels_raw:
				if typeof(entry) != TYPE_DICTIONARY:
					return "Each pixel entry must be an object with x, y, color"
				var px := int(entry.get("x", -1))
				var py := int(entry.get("y", -1))
				if px < 0 or py < 0 or px >= project.size.x or py >= project.size.y:
					continue
				var col := _parse_color(str(entry.get("color", "")))
				if col == null:
					return "Invalid color: %s" % str(entry.get("color", ""))
				var local := target_cel.ensure_canvas_point_in_bounds(Vector2i(px, py))
				img.set_pixelv_custom(local, col)
				count += 1
			return ""
	)
	if not err_msg.is_empty():
		return _err(err_msg)
	return _ok_json({"pixels_set": count, "frame": cel_res["frame"], "layer": cel_res["layer"]})


func _tool_draw_line(args: Dictionary) -> Dictionary:
	var project := Global.current_project
	if not is_instance_valid(project):
		return _err("No active project")
	var cel_res := _resolve_pixel_cel(project, args)
	if cel_res.has("error"):
		return _err(str(cel_res["error"]))
	var color := _parse_color(str(args.get("color", "")))
	if color == null:
		return _err("Invalid color: %s" % str(args.get("color", "")))
	var p0 := Vector2i(int(args.get("x0", 0)), int(args.get("y0", 0)))
	var p1 := Vector2i(int(args.get("x1", 0)), int(args.get("y1", 0)))
	var points := _bresenham_line(p0, p1)
	var cel: PixelCel = cel_res["cel"]
	var drawn := 0
	_mutate_cel_undoable(
		project,
		cel,
		"Draw Line (MCP)",
		func(target_cel: PixelCel) -> String:
			var img := target_cel.get_image()
			for pt in points:
				if pt.x < 0 or pt.y < 0 or pt.x >= project.size.x or pt.y >= project.size.y:
					continue
				var local := target_cel.ensure_canvas_point_in_bounds(pt)
				img.set_pixelv_custom(local, color)
				drawn += 1
			return ""
	)
	return _ok_json({"pixels_drawn": drawn, "frame": cel_res["frame"], "layer": cel_res["layer"]})


func _tool_draw_rect(args: Dictionary) -> Dictionary:
	var project := Global.current_project
	if not is_instance_valid(project):
		return _err("No active project")
	var cel_res := _resolve_pixel_cel(project, args)
	if cel_res.has("error"):
		return _err(str(cel_res["error"]))
	var color := _parse_color(str(args.get("color", "")))
	if color == null:
		return _err("Invalid color: %s" % str(args.get("color", "")))
	var rx := int(args.get("x", 0))
	var ry := int(args.get("y", 0))
	var rw := int(args.get("width", 0))
	var rh := int(args.get("height", 0))
	if rw <= 0 or rh <= 0:
		return _err("Rectangle width and height must be positive")
	var filled := bool(args.get("filled", true))
	var cel: PixelCel = cel_res["cel"]
	var drawn := 0
	_mutate_cel_undoable(
		project,
		cel,
		"Draw Rectangle (MCP)",
		func(target_cel: PixelCel) -> String:
			var img := target_cel.get_image()
			for py in range(ry, ry + rh):
				if py < 0 or py >= project.size.y:
					continue
				for px in range(rx, rx + rw):
					if px < 0 or px >= project.size.x:
						continue
					var is_border := px == rx or px == rx + rw - 1 or py == ry or py == ry + rh - 1
					if filled or is_border:
						var local := target_cel.ensure_canvas_point_in_bounds(Vector2i(px, py))
						img.set_pixelv_custom(local, color)
						drawn += 1
			return ""
	)
	return _ok_json({"pixels_drawn": drawn, "frame": cel_res["frame"], "layer": cel_res["layer"]})


func _tool_draw_ellipse(args: Dictionary) -> Dictionary:
	var project := Global.current_project
	if not is_instance_valid(project):
		return _err("No active project")
	var cel_res := _resolve_pixel_cel(project, args)
	if cel_res.has("error"):
		return _err(str(cel_res["error"]))
	var color := _parse_color(str(args.get("color", "")))
	if color == null:
		return _err("Invalid color: %s" % str(args.get("color", "")))
	var ex := int(args.get("x", 0))
	var ey := int(args.get("y", 0))
	var ew := int(args.get("width", 0))
	var eh := int(args.get("height", 0))
	if ew <= 0 or eh <= 0:
		return _err("Ellipse width and height must be positive")
	var filled := bool(args.get("filled", true))
	var cel: PixelCel = cel_res["cel"]
	var drawn := 0
	var cx := ex + (ew - 1) * 0.5
	var cy := ey + (eh - 1) * 0.5
	var rx := ew * 0.5
	var ry := eh * 0.5
	_mutate_cel_undoable(
		project,
		cel,
		"Draw Ellipse (MCP)",
		func(target_cel: PixelCel) -> String:
			var img := target_cel.get_image()
			var inside := {}
			for py in range(ey, ey + eh):
				for px in range(ex, ex + ew):
					var dx := (px - cx) / rx
					var dy := (py - cy) / ry
					if dx * dx + dy * dy <= 1.0:
						inside[Vector2i(px, py)] = true
			for pt: Vector2i in inside.keys():
				if pt.x < 0 or pt.y < 0 or pt.x >= project.size.x or pt.y >= project.size.y:
					continue
				if not filled:
					var is_edge := (
						not inside.has(pt + Vector2i.LEFT)
						or not inside.has(pt + Vector2i.RIGHT)
						or not inside.has(pt + Vector2i.UP)
						or not inside.has(pt + Vector2i.DOWN)
					)
					if not is_edge:
						continue
				var local := target_cel.ensure_canvas_point_in_bounds(pt)
				img.set_pixelv_custom(local, color)
				drawn += 1
			return ""
	)
	return _ok_json({"pixels_drawn": drawn, "frame": cel_res["frame"], "layer": cel_res["layer"]})


func _tool_flood_fill(args: Dictionary) -> Dictionary:
	var project := Global.current_project
	if not is_instance_valid(project):
		return _err("No active project")
	var cel_res := _resolve_pixel_cel(project, args)
	if cel_res.has("error"):
		return _err(str(cel_res["error"]))
	var sx := int(args.get("x", -1))
	var sy := int(args.get("y", -1))
	if sx < 0 or sy < 0 or sx >= project.size.x or sy >= project.size.y:
		return _err("Seed coordinates (%d, %d) out of canvas bounds" % [sx, sy])
	var fill_color := _parse_color(str(args.get("color", "")))
	if fill_color == null:
		return _err("Invalid color: %s" % str(args.get("color", "")))
	var tolerance := clampf(float(args.get("tolerance", 0.0)), 0.0, 1.0)
	var cel: PixelCel = cel_res["cel"]
	var target_color := _read_cel_pixel(cel, Vector2i(sx, sy))
	if _colors_match(target_color, fill_color, 0.0):
		return _ok_json({"pixels_filled": 0})
	var filled_count := 0
	_mutate_cel_undoable(
		project,
		cel,
		"Flood Fill (MCP)",
		func(target_cel: PixelCel) -> String:
			var img := target_cel.get_image()
			var visited := {}
			var queue: Array[Vector2i] = [Vector2i(sx, sy)]
			visited[Vector2i(sx, sy)] = true
			while not queue.is_empty():
				var cur: Vector2i = queue.pop_back()
				var cur_col := _read_cel_pixel(target_cel, cur)
				if not _colors_match(cur_col, target_color, tolerance):
					continue
				var local := target_cel.ensure_canvas_point_in_bounds(cur)
				img.set_pixelv_custom(local, fill_color)
				filled_count += 1
				for offset in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
					var nxt: Vector2i = cur + offset
					if nxt.x < 0 or nxt.y < 0 or nxt.x >= project.size.x or nxt.y >= project.size.y:
						continue
					if not visited.has(nxt):
						visited[nxt] = true
						queue.append(nxt)
			return ""
	)
	return _ok_json(
		{"pixels_filled": filled_count, "frame": cel_res["frame"], "layer": cel_res["layer"]}
	)


func _tool_clear_cel(args: Dictionary) -> Dictionary:
	var project := Global.current_project
	if not is_instance_valid(project):
		return _err("No active project")
	var cel_res := _resolve_pixel_cel(project, args)
	if cel_res.has("error"):
		return _err(str(cel_res["error"]))
	var cel: PixelCel = cel_res["cel"]
	_mutate_cel_undoable(
		project,
		cel,
		"Clear Cel (MCP)",
		func(target_cel: PixelCel) -> String:
			var img := target_cel.get_image()
			img.fill(Color(0, 0, 0, 0))
			return ""
	)
	return _ok_json({"cleared": true, "frame": cel_res["frame"], "layer": cel_res["layer"]})


func _tool_get_cel_image(args: Dictionary) -> Dictionary:
	var project := Global.current_project
	if not is_instance_valid(project):
		return _err("No active project")
	var cel_res := _resolve_pixel_cel(project, args)
	if cel_res.has("error"):
		return _err(str(cel_res["error"]))
	var cel: PixelCel = cel_res["cel"]
	var canvas_img := project.crop_image_to_project_size(cel.get_image(), cel.offset)
	var png_bytes := canvas_img.save_png_to_buffer()
	return _ok_image(png_bytes, "image/png")


func _tool_set_cel_image(args: Dictionary) -> Dictionary:
	var project := Global.current_project
	if not is_instance_valid(project):
		return _err("No active project")
	var cel_res := _resolve_pixel_cel(project, args)
	if cel_res.has("error"):
		return _err(str(cel_res["error"]))
	var b64 := str(args.get("png_base64", ""))
	if b64.is_empty():
		return _err("Missing png_base64")
	var raw := Marshalls.base64_to_raw(b64)
	var img := Image.new()
	var err := img.load_png_from_buffer(raw)
	if err != OK:
		return _err("Failed to decode PNG image (error %d)" % err)
	OpenSave.open_image_at_cel(img, cel_res["layer"], cel_res["frame"])
	return _ok_json(
		{
			"width": img.get_width(),
			"height": img.get_height(),
			"frame": cel_res["frame"],
			"layer": cel_res["layer"],
		}
	)


func _tool_render_frame(args: Dictionary) -> Dictionary:
	var project := Global.current_project
	if not is_instance_valid(project) or project.frames.is_empty():
		return _err("No active project or frames")
	var frame_idx := int(args.get("frame", project.current_frame))
	if frame_idx < 0 or frame_idx >= project.frames.size():
		return _err("Frame index out of range: %d" % frame_idx)
	var img := Image.create_empty(project.size.x, project.size.y, false, project.get_image_format())
	DrawingAlgos.blend_layers(img, project.frames[frame_idx], Vector2i.ZERO, project)
	var png_bytes := img.save_png_to_buffer()
	return _ok_image(png_bytes, "image/png")


# --- Palette & Color Tools ---


func _tool_list_palettes() -> Dictionary:
	var global_names: Array[String] = []
	for p_name in Palettes.palettes.keys():
		global_names.append(p_name)
	var project_names: Array[String] = []
	if is_instance_valid(Global.current_project):
		for p_name in Global.current_project.palettes.keys():
			project_names.append(p_name)
	var current_name := ""
	if is_instance_valid(Palettes.current_palette):
		current_name = Palettes.current_palette.name
	return _ok_json(
		{
			"current": current_name,
			"global_palettes": global_names,
			"project_palettes": project_names,
		}
	)


func _tool_get_palette(args: Dictionary) -> Dictionary:
	var palette: Palette = Palettes.current_palette
	var requested := str(args.get("name", ""))
	if not requested.is_empty():
		if Palettes.palettes.has(requested):
			palette = Palettes.palettes[requested]
		elif (
			is_instance_valid(Global.current_project)
			and Global.current_project.palettes.has(requested)
		):
			palette = Global.current_project.palettes[requested]
		else:
			return _err("Palette not found: %s" % requested)
	if not is_instance_valid(palette):
		return _err("No active palette")
	return _ok_json(build_palette_summary(palette))


func _tool_create_palette(args: Dictionary) -> Dictionary:
	var pal_name := str(args.get("name", "")).strip_edges()
	if pal_name.is_empty():
		return _err("Palette name is required")
	var raw_colors = args.get("colors", [])
	if typeof(raw_colors) != TYPE_ARRAY or raw_colors.is_empty():
		return _err("colors must be a non-empty array of hex strings")
	var color_entries := []
	for i in raw_colors.size():
		var col := _parse_color(str(raw_colors[i]))
		if col == null:
			return _err("Invalid color at index %d: %s" % [i, str(raw_colors[i])])
		color_entries.append({"color": var_to_str(col), "index": i})
	var width := mini(8, color_entries.size())
	var height := int(ceili(float(color_entries.size()) / float(maxi(1, width))))
	var data := {
		"colors": color_entries,
		"comment": "Created via MCP",
		"width": width,
		"height": height,
	}
	var is_global := bool(args.get("is_global", true))
	ExtensionsApi.palette.create_palette_from_data(pal_name, data, is_global)
	return _ok_json({"name": Palettes.current_palette.name, "color_count": color_entries.size()})


func _tool_set_active_colors(args: Dictionary) -> Dictionary:
	var updated := {}
	if args.has("left") and not str(args["left"]).is_empty():
		var left_col := _parse_color(str(args["left"]))
		if left_col == null:
			return _err("Invalid left color: %s" % str(args["left"]))
		Tools.assign_color(left_col, MOUSE_BUTTON_LEFT)
		updated["left"] = "#" + left_col.to_html(true)
	if args.has("right") and not str(args["right"]).is_empty():
		var right_col := _parse_color(str(args["right"]))
		if right_col == null:
			return _err("Invalid right color: %s" % str(args["right"]))
		Tools.assign_color(right_col, MOUSE_BUTTON_RIGHT)
		updated["right"] = "#" + right_col.to_html(true)
	return _ok_json(updated)


# --- Selection, History, Export Tools ---


func _tool_select_rect(args: Dictionary) -> Dictionary:
	var rect := Rect2i(
		int(args.get("x", 0)),
		int(args.get("y", 0)),
		int(args.get("width", 0)),
		int(args.get("height", 0))
	)
	var operation := int(args.get("operation", 0))
	ExtensionsApi.selection.select_rect(rect, operation)
	return _ok_json(
		{"x": rect.position.x, "y": rect.position.y, "width": rect.size.x, "height": rect.size.y}
	)


func _tool_clear_selection() -> Dictionary:
	ExtensionsApi.selection.clear_selection()
	return _ok_json({"cleared": true})


func _tool_undo() -> Dictionary:
	var project := Global.current_project
	if not is_instance_valid(project):
		return _err("No active project")
	if not project.undo_redo.has_undo():
		return _ok_json({"undone": false, "reason": "Nothing to undo"})
	project.undo_redo.undo()
	return _ok_json({"undone": true})


func _tool_redo() -> Dictionary:
	var project := Global.current_project
	if not is_instance_valid(project):
		return _err("No active project")
	if not project.undo_redo.has_redo():
		return _ok_json({"redone": false, "reason": "Nothing to redo"})
	project.undo_redo.redo()
	return _ok_json({"redone": true})


func _tool_export_image(args: Dictionary) -> Dictionary:
	var project := Global.current_project
	if not is_instance_valid(project) or project.frames.is_empty():
		return _err("No active project or frames")
	var path := str(args.get("path", ""))
	if path.is_empty():
		return _err("Missing destination path")
	var frame_idx := int(args.get("frame", project.current_frame))
	if frame_idx < 0 or frame_idx >= project.frames.size():
		return _err("Frame index out of range: %d" % frame_idx)
	var scale := clampi(int(args.get("scale", 1)), 1, 16)
	var img := Image.create_empty(project.size.x, project.size.y, false, project.get_image_format())
	DrawingAlgos.blend_layers(img, project.frames[frame_idx], Vector2i.ZERO, project)
	if scale > 1:
		img.resize(img.get_width() * scale, img.get_height() * scale, Image.INTERPOLATE_NEAREST)
	var ext := path.get_extension().to_lower()
	var err := OK
	match ext:
		"png":
			err = img.save_png(path)
		"webp":
			err = img.save_webp(path)
		"jpg", "jpeg":
			err = img.save_jpg(path)
		_:
			return _err("Unsupported export format '.%s' (use .png, .webp, or .jpg)" % ext)
	if err != OK:
		return _err("Failed to export image to %s (error %d)" % [path, err])
	return _ok_json(
		{"exported": path, "width": img.get_width(), "height": img.get_height(), "frame": frame_idx}
	)


# --- Helpers ---


static func build_project_summary(project: Project) -> Dictionary:
	var layers_info := []
	for i in project.layers.size():
		layers_info.append(_serialize_layer(project.layers[i], i))
	var frames_info := []
	for i in project.frames.size():
		frames_info.append({"index": i, "duration": project.frames[i].duration})
	var tags_info := []
	for tag in project.animation_tags:
		(
			tags_info
			. append(
				{
					"name": tag.name,
					"from": tag.from,
					"to": tag.to,
					"color": "#" + tag.color.to_html(true),
				}
			)
		)
	return {
		"name": project.name,
		"width": project.size.x,
		"height": project.size.y,
		"fps": project.fps,
		"current_frame": project.current_frame,
		"current_layer": project.current_layer,
		"layers": layers_info,
		"frames": frames_info,
		"animation_tags": tags_info,
	}


static func build_palette_summary(palette: Palette) -> Dictionary:
	var color_list := []
	var indices := palette.colors.keys()
	indices.sort()
	for idx in indices:
		var pc: Palette.PaletteColor = palette.colors[idx]
		color_list.append({"index": idx, "hex": "#" + pc.color.to_html(true)})
	return {
		"name": palette.name,
		"width": palette.width,
		"height": palette.height,
		"is_project_palette": palette.is_project_palette,
		"colors": color_list,
	}


static func _serialize_layer(layer: BaseLayer, index: int) -> Dictionary:
	return {
		"index": index,
		"name": layer.name,
		"type": layer.get_class_name(),
		"visible": layer.visible,
		"locked": layer.locked,
		"opacity": layer.opacity,
	}


func _resolve_pixel_cel(project: Project, args: Dictionary) -> Dictionary:
	var frame_idx := int(args.get("frame", project.current_frame))
	var layer_idx := int(args.get("layer", project.current_layer))
	if frame_idx < 0 or frame_idx >= project.frames.size():
		return {"error": "Frame index out of range: %d" % frame_idx}
	if layer_idx < 0 or layer_idx >= project.layers.size():
		return {"error": "Layer index out of range: %d" % layer_idx}
	var cel := project.frames[frame_idx].cels[layer_idx]
	if not cel is PixelCel:
		return {"error": "Cel at frame %d, layer %d is not a PixelCel" % [frame_idx, layer_idx]}
	return {"cel": cel, "frame": frame_idx, "layer": layer_idx}


func _mutate_cel_undoable(
	project: Project, cel: PixelCel, action_name: String, mutator: Callable
) -> String:
	var undo_data := {}
	project.serialize_cel_undo_data([cel], undo_data)
	var err_msg: String = mutator.call(cel)
	if not err_msg.is_empty():
		return err_msg
	cel.shrink_to_content()
	if cel is CelTileMap:
		(cel as CelTileMap).update_tilemap()
	var redo_data := {}
	project.serialize_cel_undo_data([cel], redo_data)
	project.undo_redo.create_action(action_name)
	project.deserialize_cel_undo_data(redo_data, undo_data)
	project.undo_redo.add_do_method(cel.update_texture)
	project.undo_redo.add_undo_method(cel.update_texture)
	project.undo_redo.add_do_method(Global.undo_or_redo.bind(false))
	project.undo_redo.add_undo_method(Global.undo_or_redo.bind(true))
	project.undo_redo.commit_action()
	return ""


func _read_cel_pixel(cel: PixelCel, canvas_pos: Vector2i) -> Color:
	var local := canvas_pos - cel.offset
	var img := cel.get_image()
	if local.x < 0 or local.y < 0 or local.x >= img.get_width() or local.y >= img.get_height():
		return Color(0, 0, 0, 0)
	return img.get_pixelv(local)


func _parse_color(hex_str: String) -> Variant:
	var cleaned := hex_str.strip_edges()
	if cleaned.is_empty():
		return null
	if Color.html_is_valid(cleaned):
		return Color.html(cleaned)
	return null


func _colors_match(a: Color, b: Color, tolerance: float) -> bool:
	if tolerance <= 0.0:
		return a.r8 == b.r8 and a.g8 == b.g8 and a.b8 == b.b8 and a.a8 == b.a8
	return (
		absf(a.r - b.r) <= tolerance
		and absf(a.g - b.g) <= tolerance
		and absf(a.b - b.b) <= tolerance
		and absf(a.a - b.a) <= tolerance
	)


func _bresenham_line(p0: Vector2i, p1: Vector2i) -> Array[Vector2i]:
	var pts: Array[Vector2i] = []
	var x0 := p0.x
	var y0 := p0.y
	var x1 := p1.x
	var y1 := p1.y
	var dx := absi(x1 - x0)
	var sx := 1 if x0 < x1 else -1
	var dy := -absi(y1 - y0)
	var sy := 1 if y0 < y1 else -1
	var err := dx + dy
	while true:
		pts.append(Vector2i(x0, y0))
		if x0 == x1 and y0 == y1:
			break
		var e2 := 2 * err
		if e2 >= dy:
			err += dy
			x0 += sx
		if e2 <= dx:
			err += dx
			y0 += sy
	return pts


func _schema(
	tool_name: String, description: String, properties: Dictionary, required: Array[String] = []
) -> Dictionary:
	return {
		"name": tool_name,
		"description": description,
		"inputSchema":
		{
			"type": "object",
			"properties": properties,
			"required": required,
		},
	}


func _ok_json(data: Variant) -> Dictionary:
	return {
		"content": [{"type": "text", "text": JSON.stringify(data, "\t")}],
		"isError": false,
	}


func _ok_image(png_bytes: PackedByteArray, mime_type: String) -> Dictionary:
	return {
		"content":
		[
			{
				"type": "image",
				"data": Marshalls.raw_to_base64(png_bytes),
				"mimeType": mime_type,
			}
		],
		"isError": false,
	}


func _err(message: String) -> Dictionary:
	return {
		"content": [{"type": "text", "text": message}],
		"isError": true,
	}
