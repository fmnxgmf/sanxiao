extends Node

const UI_MANAGER := preload("res://addons/ds_ui/runtime/ui_manager.gd")
const DEBUG_LOG := preload("res://addons/ds_ui/runtime/debug_log.gd")
const DEBUG_SETTINGS := preload("res://addons/ds_ui/runtime/debug_settings.gd")

var _ui_manager: Node = null
var _debug_log: Node = null
var _debug_settings: Node = null


func _ready() -> void:
	if _ui_manager != null and _debug_log != null and _debug_settings != null:
		return

	if _debug_log == null:
		_debug_log = DEBUG_LOG.new()
		_debug_log.name = "DebugLog"
		add_child(_debug_log)

	if _debug_settings == null:
		_debug_settings = DEBUG_SETTINGS.new()
		_debug_settings.name = "DebugSettings"
		add_child(_debug_settings)

	if _ui_manager == null:
		_ui_manager = UI_MANAGER.new()
		_ui_manager.name = "UiManager"
		add_child(_ui_manager)
		call_deferred("_initialize_ui_manager")


func _initialize_ui_manager() -> void:
	if _ui_manager == null or not is_instance_valid(_ui_manager):
		return
	if _ui_manager.has_method("initialize"):
		_ui_manager.initialize(get_tree().root)
