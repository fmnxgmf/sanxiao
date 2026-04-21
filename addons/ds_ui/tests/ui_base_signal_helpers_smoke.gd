@tool
extends SceneTree

const UI_BASE_SCRIPT := preload("res://addons/ds_ui/runtime/ui_base.gd")
const DEBUG_LOG_SCRIPT := preload("res://addons/ds_ui/runtime/debug_log.gd")

var _change_count := 0


func _init() -> void:
	var ui = UI_BASE_SCRIPT.new()
	var debug_log = DEBUG_LOG_SCRIPT.new()
	get_root().add_child(ui)
	get_root().add_child(debug_log)

	var changed_callable := Callable(self, "_on_log_changed")
	ui.connect_if_needed(debug_log, &"changed", changed_callable)
	ui.connect_if_needed(debug_log, &"changed", changed_callable)

	debug_log.log_message("first")
	assert(_change_count == 1, "connect_if_needed should only connect a callable once")

	ui.disconnect_if_needed(debug_log, &"changed", changed_callable)
	debug_log.log_message("second")
	assert(_change_count == 1, "disconnect_if_needed should remove the existing callable connection")

	ui.queue_free()
	debug_log.queue_free()
	quit()


func _on_log_changed(_latest_text: String) -> void:
	_change_count += 1
