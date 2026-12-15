class_name MCPProtocol
extends RefCounted
## JSON-RPC 2.0 and Model Context Protocol (MCP) message dispatcher.

const PROTOCOL_VERSION := "2025-03-26"
const SUPPORTED_VERSIONS := ["2025-03-26", "2024-11-05"]
const SERVER_NAME := "pixelorama-mcp"

const ERR_PARSE := -32700
const ERR_INVALID_REQUEST := -32600
const ERR_METHOD_NOT_FOUND := -32601
const ERR_INVALID_PARAMS := -32602
const ERR_INTERNAL := -32603

var tools: MCPTools
var resources: MCPResources


func _init() -> void:
	tools = MCPTools.new()
	resources = MCPResources.new()


## Parses a raw JSON-RPC payload and returns a Dictionary with:
## - "status": HTTP status code (200, 202, 400)
## - "body": String JSON response (empty for 202 Accepted notifications)
func handle_json_rpc(raw_body: String) -> Dictionary:
	if raw_body.strip_edges().is_empty():
		return _http_json(400, _error_response(null, ERR_INVALID_REQUEST, "Empty request body"))

	var json := JSON.new()
	var parse_err := json.parse(raw_body)
	if parse_err != OK:
		var msg := "Parse error at line %d: %s" % [json.get_error_line(), json.get_error_message()]
		return _http_json(400, _error_response(null, ERR_PARSE, msg))

	var payload = json.data
	if typeof(payload) == TYPE_ARRAY:
		if payload.is_empty():
			return _http_json(
				400, _error_response(null, ERR_INVALID_REQUEST, "Empty batch request")
			)
		var responses := []
		for item in payload:
			var single := _dispatch_message(item)
			if not single.is_empty():
				responses.append(single)
		if responses.is_empty():
			return {"status": 202, "body": ""}
		return _http_json(200, responses)

	if typeof(payload) != TYPE_DICTIONARY:
		return _http_json(
			400, _error_response(null, ERR_INVALID_REQUEST, "Request must be a JSON object")
		)

	var response := _dispatch_message(payload)
	if response.is_empty():
		return {"status": 202, "body": ""}
	return _http_json(200, response)


func _dispatch_message(msg: Variant) -> Dictionary:
	if typeof(msg) != TYPE_DICTIONARY:
		return _error_response(null, ERR_INVALID_REQUEST, "Invalid JSON-RPC message")

	var dict: Dictionary = msg
	if dict.get("jsonrpc", "") != "2.0":
		return _error_response(
			dict.get("id", null), ERR_INVALID_REQUEST, "Invalid or missing jsonrpc version"
		)

	var has_id := dict.has("id")
	var req_id = dict.get("id", null)
	var method = dict.get("method", "")
	if typeof(method) != TYPE_STRING or method.is_empty():
		if not has_id:
			return {}
		return _error_response(req_id, ERR_INVALID_REQUEST, "Missing method name")

	var params: Dictionary = {}
	if dict.has("params"):
		if typeof(dict["params"]) == TYPE_DICTIONARY:
			params = dict["params"]
		elif dict["params"] != null:
			return _error_response(req_id, ERR_INVALID_PARAMS, "Params must be a JSON object")

	# Notifications have no "id" and must not produce a JSON-RPC response body.
	if not has_id:
		_handle_notification(method, params)
		return {}

	match method:
		"initialize":
			return _ok_response(req_id, _handle_initialize(params))
		"ping":
			return _ok_response(req_id, {})
		"tools/list":
			return _ok_response(req_id, {"tools": tools.list_tools()})
		"tools/call":
			return _handle_tools_call(req_id, params)
		"resources/list":
			return _ok_response(req_id, {"resources": resources.list_resources()})
		"resources/read":
			return _handle_resources_read(req_id, params)
		"prompts/list":
			return _ok_response(req_id, {"prompts": []})
		_:
			return _error_response(req_id, ERR_METHOD_NOT_FOUND, "Method not found: %s" % method)


func _handle_notification(_method: String, _params: Dictionary) -> void:
	# Standard MCP notifications (notifications/initialized, notifications/cancelled, etc.)
	# are acknowledged with HTTP 202 and no JSON-RPC body.
	pass


func _handle_initialize(params: Dictionary) -> Dictionary:
	var requested_version: String = str(params.get("protocolVersion", PROTOCOL_VERSION))
	var negotiated_version := PROTOCOL_VERSION
	if requested_version in SUPPORTED_VERSIONS:
		negotiated_version = requested_version

	var app_version := str(ProjectSettings.get_setting("application/config/version", "dev"))
	return {
		"protocolVersion": negotiated_version,
		"capabilities":
		{
			"tools": {"listChanged": false},
			"resources": {"subscribe": false, "listChanged": false},
		},
		"serverInfo":
		{
			"name": SERVER_NAME,
			"version": app_version,
		},
		"instructions":
		(
			"Pixelorama MCP server for creating, inspecting, and editing pixel art. "
			+ "Draw directly on named layers using geometric primitives (draw_rect, "
			+ "draw_ellipse, draw_line, flood_fill) first and small set_pixels batches "
			+ "for fine details—do not draft sprites as ASCII grids. Call render_frame "
			+ "after each pass to visually inspect and refine your work."
		),
	}


func _handle_tools_call(req_id: Variant, params: Dictionary) -> Dictionary:
	var tool_name := str(params.get("name", ""))
	if tool_name.is_empty():
		return _error_response(req_id, ERR_INVALID_PARAMS, "Missing required parameter: name")

	var arguments: Dictionary = {}
	if params.has("arguments") and params["arguments"] != null:
		if typeof(params["arguments"]) != TYPE_DICTIONARY:
			return _error_response(req_id, ERR_INVALID_PARAMS, "arguments must be an object")
		arguments = params["arguments"]

	if not tools.has_tool(tool_name):
		return _error_response(req_id, ERR_INVALID_PARAMS, "Unknown tool: %s" % tool_name)

	var result := tools.call_tool(tool_name, arguments)
	return _ok_response(req_id, result)


func _handle_resources_read(req_id: Variant, params: Dictionary) -> Dictionary:
	var uri := str(params.get("uri", ""))
	if uri.is_empty():
		return _error_response(req_id, ERR_INVALID_PARAMS, "Missing required parameter: uri")

	var result := resources.read_resource(uri)
	if result.has("error"):
		return _error_response(req_id, ERR_INVALID_PARAMS, str(result["error"]))
	return _ok_response(req_id, result)


func _ok_response(req_id: Variant, result: Variant) -> Dictionary:
	return {"jsonrpc": "2.0", "id": req_id, "result": result}


func _error_response(req_id: Variant, code: int, message: String) -> Dictionary:
	return {
		"jsonrpc": "2.0",
		"id": req_id,
		"error": {"code": code, "message": message},
	}


func _http_json(status: int, payload: Variant) -> Dictionary:
	return {"status": status, "body": JSON.stringify(payload)}
