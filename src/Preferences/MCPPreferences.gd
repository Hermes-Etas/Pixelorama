extends VBoxContainer
## Manages live status and server actions in the MCP Preferences panel.

@onready var host_line_edit: LineEdit = $MCPContainer/MCPHost
@onready var port_spin_box: SpinBox = $MCPContainer/MCPPort
@onready var status_label: Label = $MCPStatusContainer/MCPStatusLabel
@onready var copy_endpoint_button: Button = $MCPStatusContainer/MCPActions/CopyEndpointButton
@onready var restart_server_button: Button = $MCPStatusContainer/MCPActions/RestartServerButton


func _ready() -> void:
	MCPServer.server_started.connect(_on_server_state_changed)
	MCPServer.server_stopped.connect(_update_status)
	copy_endpoint_button.pressed.connect(_on_copy_endpoint_pressed)
	restart_server_button.pressed.connect(_on_restart_server_pressed)
	host_line_edit.text_submitted.connect(_on_host_submitted)
	_update_status()


func _on_server_state_changed(_host: String, _port: int) -> void:
	_update_status()


func _update_status() -> void:
	if MCPServer.is_running():
		status_label.text = tr("Status: Running (%s)") % MCPServer.get_endpoint_url()
		copy_endpoint_button.disabled = false
		restart_server_button.text = tr("Restart Server")
	else:
		status_label.text = tr("Status: Stopped")
		copy_endpoint_button.disabled = true
		restart_server_button.text = tr("Start Server")


func _on_copy_endpoint_pressed() -> void:
	var endpoint := MCPServer.get_endpoint_url()
	DisplayServer.clipboard_set(endpoint)
	Global.notification_label(tr("MCP endpoint copied to clipboard"))


func _on_restart_server_pressed() -> void:
	var err := MCPServer.start_server(Global.mcp_host, Global.mcp_port)
	if err != OK:
		status_label.text = (
			tr("Status: Failed to start on %s:%d (error %d)")
			% [Global.mcp_host, Global.mcp_port, err]
		)
	else:
		_update_status()


func _on_host_submitted(_new_text: String) -> void:
	if MCPServer.is_running():
		_on_restart_server_pressed()
