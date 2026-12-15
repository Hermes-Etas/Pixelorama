class_name MCPResources
extends RefCounted
## Exposes Pixelorama editor state as MCP resources.

const URI_CURRENT_PROJECT := "pixelorama://project/current"
const URI_CURRENT_FRAME := "pixelorama://project/current/frame"
const URI_CURRENT_PALETTE := "pixelorama://palette/current"
const URI_PROJECTS_LIST := "pixelorama://projects"


func list_resources() -> Array[Dictionary]:
	return [
		{
			"uri": URI_CURRENT_PROJECT,
			"name": "Current Project",
			"description": "Metadata, layers, frames, and animation tags of the active project.",
			"mimeType": "application/json",
		},
		{
			"uri": URI_CURRENT_FRAME,
			"name": "Current Frame Image",
			"description": "Blended PNG image of the currently selected frame.",
			"mimeType": "image/png",
		},
		{
			"uri": URI_CURRENT_PALETTE,
			"name": "Current Palette",
			"description": "Colors in the currently selected palette.",
			"mimeType": "application/json",
		},
		{
			"uri": URI_PROJECTS_LIST,
			"name": "Open Projects",
			"description": "Summary of all currently open projects in Pixelorama.",
			"mimeType": "application/json",
		},
	]


func read_resource(uri: String) -> Dictionary:
	match uri:
		URI_CURRENT_PROJECT:
			return _read_current_project()
		URI_CURRENT_FRAME:
			return _read_current_frame()
		URI_CURRENT_PALETTE:
			return _read_current_palette()
		URI_PROJECTS_LIST:
			return _read_projects_list()
		_:
			return {"error": "Unknown resource URI: %s" % uri}


func _read_current_project() -> Dictionary:
	var project := Global.current_project
	if not is_instance_valid(project):
		return {"error": "No active project"}
	var info := MCPTools.build_project_summary(project)
	return {
		"contents":
		[
			{
				"uri": URI_CURRENT_PROJECT,
				"mimeType": "application/json",
				"text": JSON.stringify(info, "\t"),
			}
		]
	}


func _read_current_frame() -> Dictionary:
	var project := Global.current_project
	if not is_instance_valid(project) or project.frames.is_empty():
		return {"error": "No active project or frames"}
	var frame := project.frames[project.current_frame]
	var img := Image.create_empty(project.size.x, project.size.y, false, project.get_image_format())
	DrawingAlgos.blend_layers(img, frame, Vector2i.ZERO, project)
	var png_bytes := img.save_png_to_buffer()
	return {
		"contents":
		[
			{
				"uri": URI_CURRENT_FRAME,
				"mimeType": "image/png",
				"blob": Marshalls.raw_to_base64(png_bytes),
			}
		]
	}


func _read_current_palette() -> Dictionary:
	var palette := Palettes.current_palette
	if not is_instance_valid(palette):
		return {
			"contents":
			[
				{
					"uri": URI_CURRENT_PALETTE,
					"mimeType": "application/json",
					"text": JSON.stringify({"name": "", "colors": []}),
				}
			]
		}
	var data := MCPTools.build_palette_summary(palette)
	return {
		"contents":
		[
			{
				"uri": URI_CURRENT_PALETTE,
				"mimeType": "application/json",
				"text": JSON.stringify(data, "\t"),
			}
		]
	}


func _read_projects_list() -> Dictionary:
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
	return {
		"contents":
		[
			{
				"uri": URI_PROJECTS_LIST,
				"mimeType": "application/json",
				"text": JSON.stringify({"projects": items}, "\t"),
			}
		]
	}
