extends Node
## Built-in Model Context Protocol (MCP) Streamable HTTP server autoload.
##
## Listens on localhost (default 127.0.0.1:3847) using Godot's non-blocking
## TCPServer so all Pixelorama project/image/UndoRedo mutations run safely on
## the main thread without blocking the editor UI.

signal server_started(host: String, port: int)
signal server_stopped

const DEFAULT_HOST := "127.0.0.1"
const DEFAULT_PORT := 3847
const MAX_BODY_BYTES := 16 * 1024 * 1024  # 16 MiB
const CLIENT_TIMEOUT_MS := 10000

var cli_requested := false

var _tcp_server: TCPServer
var _clients: Array[ClientConnection] = []
var _protocol: MCPProtocol
var _host := DEFAULT_HOST
var _port := DEFAULT_PORT
var _session_id := ""


class ClientConnection:
	var peer: StreamPeerTCP
	var buffer := PackedByteArray()
	var created_ms := 0

	func _init(p: StreamPeerTCP) -> void:
		peer = p
		created_ms = Time.get_ticks_msec()


func _ready() -> void:
	# Keep responding to MCP requests even when the editor window is unfocused/paused.
	process_mode = Node.PROCESS_MODE_ALWAYS
	_protocol = MCPProtocol.new()
	_session_id = _generate_session_id()
	if OS.get_name() == "Web":
		set_process(false)
		return
	if Global.mcp_enabled:
		start_server(Global.mcp_host, Global.mcp_port)
	else:
		set_process(false)


func _exit_tree() -> void:
	stop_server()


func is_running() -> bool:
	return _tcp_server != null and _tcp_server.is_listening()


func get_endpoint_url() -> String:
	return "http://%s:%d/mcp" % [_host, _port]


func start_server(host := DEFAULT_HOST, port := DEFAULT_PORT) -> Error:
	if OS.get_name() == "Web":
		return ERR_UNAVAILABLE
	stop_server()
	_host = host if not host.is_empty() else DEFAULT_HOST
	_port = clampi(port, 1, 65535)
	_tcp_server = TCPServer.new()
	var err := _tcp_server.listen(_port, _host)
	if err != OK:
		push_error(
			"Pixelorama MCPServer failed to listen on %s:%d (error %d)" % [_host, _port, err]
		)
		_tcp_server = null
		set_process(false)
		return err
	set_process(true)
	print("Pixelorama MCP server listening on %s" % get_endpoint_url())
	server_started.emit(_host, _port)
	return OK


func stop_server() -> void:
	for client in _clients:
		client.peer.disconnect_from_host()
	_clients.clear()
	if _tcp_server != null:
		_tcp_server.stop()
		_tcp_server = null
		server_stopped.emit()
	set_process(false)


func _process(_delta: float) -> void:
	if not is_running():
		return
	while _tcp_server.is_connection_available():
		var peer := _tcp_server.take_connection()
		if peer != null:
			_clients.append(ClientConnection.new(peer))

	var now_ms := Time.get_ticks_msec()
	var i := _clients.size() - 1
	while i >= 0:
		var client := _clients[i]
		client.peer.poll()
		var status := client.peer.get_status()
		if status == StreamPeerTCP.STATUS_ERROR or status == StreamPeerTCP.STATUS_NONE:
			_clients.remove_at(i)
			i -= 1
			continue
		if status == StreamPeerTCP.STATUS_CONNECTED:
			var avail := client.peer.get_available_bytes()
			if avail > 0:
				var res := client.peer.get_partial_data(avail)
				if res[0] == OK and res[1].size() > 0:
					client.buffer.append_array(res[1])
			if _try_handle_http_request(client):
				client.peer.disconnect_from_host()
				_clients.remove_at(i)
				i -= 1
				continue
		if now_ms - client.created_ms > CLIENT_TIMEOUT_MS:
			client.peer.disconnect_from_host()
			_clients.remove_at(i)
		i -= 1


func _try_handle_http_request(client: ClientConnection) -> bool:
	var header_end := _find_header_end(client.buffer)
	if header_end < 0:
		if client.buffer.size() > 65536:
			_send_http_response(
				client.peer, 413, "application/json", '{"error":"Headers too large"}'
			)
			return true
		return false

	var header_text := client.buffer.slice(0, header_end).get_string_from_utf8()
	var lines := header_text.split("\r\n")
	if lines.is_empty():
		_send_http_response(client.peer, 400, "application/json", '{"error":"Malformed request"}')
		return true

	var req_parts := lines[0].split(" ")
	if req_parts.size() < 2:
		_send_http_response(
			client.peer, 400, "application/json", '{"error":"Invalid request line"}'
		)
		return true
	var method := req_parts[0].to_upper()
	var raw_path := req_parts[1]
	var path := raw_path.split("?")[0]

	var headers := {}
	for idx in range(1, lines.size()):
		var colon := lines[idx].find(":")
		if colon > 0:
			var key := lines[idx].substr(0, colon).strip_edges().to_lower()
			var val := lines[idx].substr(colon + 1).strip_edges()
			headers[key] = val

	var content_length := int(headers.get("content-length", "0"))
	if content_length < 0 or content_length > MAX_BODY_BYTES:
		_send_http_response(client.peer, 413, "application/json", '{"error":"Payload too large"}')
		return true

	var body_start := header_end + 4
	if client.buffer.size() < body_start + content_length:
		return false

	var body_bytes := client.buffer.slice(body_start, body_start + content_length)
	var body_text := body_bytes.get_string_from_utf8()
	_route_http_request(client.peer, method, path, body_text)
	return true


func _route_http_request(peer: StreamPeerTCP, method: String, path: String, body: String) -> void:
	if method == "OPTIONS":
		_send_http_response(peer, 204, "text/plain", "")
		return

	if path == "/health" and method == "GET":
		var health := (
			JSON
			. stringify(
				{
					"status": "ok",
					"server": MCPProtocol.SERVER_NAME,
					"protocolVersion": MCPProtocol.PROTOCOL_VERSION,
				}
			)
		)
		_send_http_response(peer, 200, "application/json", health)
		return

	if path != "/mcp" and path != "/":
		_send_http_response(peer, 404, "application/json", '{"error":"Not found"}')
		return

	match method:
		"POST":
			var result := _protocol.handle_json_rpc(body)
			var status_code: int = int(result.get("status", 200))
			var resp_body: String = str(result.get("body", ""))
			_send_http_response(peer, status_code, "application/json", resp_body)
		"DELETE":
			_session_id = _generate_session_id()
			_send_http_response(peer, 200, "application/json", '{"sessionClosed":true}')
		"GET":
			# Streamable HTTP GET is optional when server does not push unsolicited SSE events.
			_send_http_response(
				peer, 405, "application/json", '{"error":"SSE stream not enabled; use POST /mcp"}'
			)
		_:
			_send_http_response(peer, 405, "application/json", '{"error":"Method not allowed"}')


func _send_http_response(
	peer: StreamPeerTCP, status_code: int, content_type: String, body: String
) -> void:
	var reason := _http_reason(status_code)
	var body_bytes := body.to_utf8_buffer()
	var header := (
		"HTTP/1.1 %d %s\r\n" % [status_code, reason]
		+ "Content-Type: %s; charset=utf-8\r\n" % content_type
		+ "Content-Length: %d\r\n" % body_bytes.size()
		+ "Mcp-Session-Id: %s\r\n" % _session_id
		+ "Access-Control-Allow-Origin: *\r\n"
		+ "Access-Control-Allow-Methods: GET, POST, DELETE, OPTIONS\r\n"
		+ "Access-Control-Allow-Headers: Content-Type, Accept, Mcp-Session-Id\r\n"
		+ "Connection: close\r\n"
		+ "\r\n"
	)
	peer.put_data(header.to_utf8_buffer())
	if body_bytes.size() > 0:
		peer.put_data(body_bytes)


func _find_header_end(buf: PackedByteArray) -> int:
	var n := buf.size()
	for i in range(n - 3):
		if buf[i] == 13 and buf[i + 1] == 10 and buf[i + 2] == 13 and buf[i + 3] == 10:
			return i
	return -1


func _http_reason(code: int) -> String:
	match code:
		200:
			return "OK"
		202:
			return "Accepted"
		204:
			return "No Content"
		400:
			return "Bad Request"
		404:
			return "Not Found"
		405:
			return "Method Not Allowed"
		413:
			return "Payload Too Large"
		_:
			return "Internal Server Error"


func _generate_session_id() -> String:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	return "%08x%08x%08x%08x" % [rng.randi(), rng.randi(), rng.randi(), rng.randi()]
