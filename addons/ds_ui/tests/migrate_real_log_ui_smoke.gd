@tool
extends SceneTree

const TARGET_SCENE := "res://prefab/ui/debug/Log.tscn"
const GENERATOR_SCRIPT := preload("res://addons/ds_ui/generator/ui_generator.gd")
const UI_MANAGER_SCRIPT := preload("res://addons/ds_ui/runtime/ui_manager.gd")
const DEBUG_LOG_SCRIPT := preload("res://addons/ds_ui/runtime/debug_log.gd")
const PANEL_SCRIPT_PATH := "res://src/game/ui/debug/log/LogPanel.gd"
const METADATA_PATH := "res://src/game/ui/debug/log/Log.ui.json"
const RUNTIME_SCENE_PATH := "res://prefab/ui_gd/debug/Log.tscn"


func _init() -> void:
	var packed_scene: PackedScene = load(TARGET_SCENE)
	assert(packed_scene != null, "Real Log UI scene must load")

	var root := packed_scene.instantiate()
	var generator = GENERATOR_SCRIPT.new()
	var result: Dictionary = generator.generate_for_scene_root(root, TARGET_SCENE)
	root.queue_free()

	assert(result.get("ok", false), "GenerateUiCode should succeed for the real Log UI scene")
	assert(result.get("ui_id", "") == "debug/Log", "Generator should derive the real Log ui_id")
	assert(FileAccess.file_exists(PANEL_SCRIPT_PATH), "Real Log panel script should be generated")
	assert(FileAccess.file_exists(METADATA_PATH), "Real Log metadata should be generated")
	assert(FileAccess.file_exists(RUNTIME_SCENE_PATH), "A pure GDScript runtime copy should be generated")

	var debug_log = DEBUG_LOG_SCRIPT.new()
	debug_log.name = "DebugLog"
	get_root().add_child(debug_log)

	var ui_manager = UI_MANAGER_SCRIPT.new()
	get_root().add_child(ui_manager)
	ui_manager.initialize(get_root())
	ui_manager.reload_registry()

	var ui := ui_manager.open_ui("debug/Log")
	assert(ui != null, "UiManager should open the migrated real Log UI")
	assert(ui.get_ui_id() == "debug/Log", "Migrated real Log UI should preserve its ui_id")
	assert(ui.get_ui_metadata().get("root_name", "") == "Log", "Migrated real Log metadata should load")

	debug_log.log_message("hello migrated log")
	await process_frame

	var log_label: Label = ui.get_node("VBoxContainer/ScrollContainer/LogText")
	assert(log_label.text.contains("hello migrated log"), "Real Log UI should display runtime log text")

	var clear_button: Button = ui.get_node("VBoxContainer/Clear")
	clear_button.pressed.emit()
	await process_frame
	assert(log_label.text == "", "Real Log UI should clear displayed log text")

	ui_manager.close_ui(ui)
	await process_frame
	debug_log.queue_free()
	quit()
