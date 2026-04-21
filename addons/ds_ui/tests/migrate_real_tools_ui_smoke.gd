@tool
extends SceneTree

const TARGET_SCENE := "res://prefab/ui/debug/Tools.tscn"
const GENERATOR_SCRIPT := preload("res://addons/ds_ui/generator/ui_generator.gd")
const UI_MANAGER_SCRIPT := preload("res://addons/ds_ui/runtime/ui_manager.gd")
const DEBUG_SETTINGS_SCRIPT := preload("res://addons/ds_ui/runtime/debug_settings.gd")
const DEBUG_LOG_SCRIPT := preload("res://addons/ds_ui/runtime/debug_log.gd")
const PANEL_SCRIPT_PATH := "res://src/game/ui/debug/tools/ToolsPanel.gd"
const METADATA_PATH := "res://src/game/ui/debug/tools/Tools.ui.json"
const RUNTIME_SCENE_PATH := "res://prefab/ui_gd/debug/Tools.tscn"


func _init() -> void:
	var packed_scene: PackedScene = load(TARGET_SCENE)
	assert(packed_scene != null, "Real Tools UI scene must load")

	var root := packed_scene.instantiate()
	var generator = GENERATOR_SCRIPT.new()
	var result: Dictionary = generator.generate_for_scene_root(root, TARGET_SCENE)
	root.queue_free()

	assert(result.get("ok", false), "GenerateUiCode should succeed for the real Tools UI scene")
	assert(result.get("ui_id", "") == "debug/Tools", "Generator should derive the real Tools ui_id")
	assert(FileAccess.file_exists(PANEL_SCRIPT_PATH), "Real Tools panel script should be generated")
	assert(FileAccess.file_exists(METADATA_PATH), "Real Tools metadata should be generated")
	assert(FileAccess.file_exists(RUNTIME_SCENE_PATH), "A pure GDScript runtime copy should be generated")

	var debug_settings = DEBUG_SETTINGS_SCRIPT.new()
	debug_settings.name = "DebugSettings"
	debug_settings.show_fps = true
	debug_settings.fps_limit = 144
	debug_settings.debug_draw = false
	debug_settings.max_hp = 250
	debug_settings.hp = 125
	debug_settings.max_shield = 75
	debug_settings.shield = 25
	debug_settings.camera_zoom = 1.0
	get_root().add_child(debug_settings)

	var debug_log = DEBUG_LOG_SCRIPT.new()
	debug_log.name = "DebugLog"
	get_root().add_child(debug_log)

	var ui_manager = UI_MANAGER_SCRIPT.new()
	get_root().add_child(ui_manager)
	ui_manager.initialize(get_root())
	ui_manager.reload_registry()

	var ui := ui_manager.open_ui("debug/Tools")
	assert(ui != null, "UiManager should open the migrated real Tools UI")
	assert(ui.get_ui_id() == "debug/Tools", "Migrated real Tools UI should preserve its ui_id")

	var fps_check: CheckButton = ui.get_node("HFlowContainer/FpsCheck")
	var fps_input: LineEdit = ui.get_node("HFlowContainer/HBoxContainer/FPSInput")
	var debug_draw_check: CheckButton = ui.get_node("HFlowContainer/DebugDrawCheck")
	var max_hp_input: LineEdit = ui.get_node("HFlowContainer/HBoxContainer3/MaxHpInput")
	var hp_input: LineEdit = ui.get_node("HFlowContainer/HBoxContainer4/HpInput")
	var max_shield_input: LineEdit = ui.get_node("HFlowContainer/HBoxContainer5/MaxShieldInput")
	var shield_input: LineEdit = ui.get_node("HFlowContainer/HBoxContainer6/ShieldInput")

	assert(fps_check.button_pressed, "Tools UI should reflect the current show_fps setting")
	assert(fps_input.text == "144", "Tools UI should reflect the current fps_limit setting")
	assert(not debug_draw_check.button_pressed, "Tools UI should reflect the current debug_draw setting")
	assert(max_hp_input.text == "250", "Tools UI should reflect the current max_hp setting")
	assert(hp_input.text == "125", "Tools UI should reflect the current hp setting")
	assert(max_shield_input.text == "75", "Tools UI should reflect the current max_shield setting")
	assert(shield_input.text == "25", "Tools UI should reflect the current shield setting")

	fps_check.button_pressed = false
	fps_check.pressed.emit()
	assert(not debug_settings.show_fps, "Pressing the fps check should update debug settings")

	fps_input.text = "30"
	var fps_button: Button = ui.get_node("HFlowContainer/HBoxContainer/FPSBtn")
	fps_button.pressed.emit()
	assert(debug_settings.fps_limit == 30, "Pressing the fps apply button should update debug settings")

	debug_draw_check.button_pressed = true
	debug_draw_check.pressed.emit()
	assert(debug_settings.debug_draw, "Pressing the debug draw check should update debug settings")

	max_hp_input.text = "300"
	var max_hp_button: Button = ui.get_node("HFlowContainer/HBoxContainer3/MaxHpBtn")
	max_hp_button.pressed.emit()
	assert(debug_settings.max_hp == 300, "Pressing the max hp button should update debug settings")

	hp_input.text = "200"
	var hp_button: Button = ui.get_node("HFlowContainer/HBoxContainer4/HpBtn")
	hp_button.pressed.emit()
	assert(debug_settings.hp == 200, "Pressing the hp button should update debug settings")

	max_shield_input.text = "90"
	var max_shield_button: Button = ui.get_node("HFlowContainer/HBoxContainer5/MaxShieldBtn")
	max_shield_button.pressed.emit()
	assert(debug_settings.max_shield == 90, "Pressing the max shield button should update debug settings")

	shield_input.text = "45"
	var shield_button: Button = ui.get_node("HFlowContainer/HBoxContainer6/ShieldBtn")
	shield_button.pressed.emit()
	assert(debug_settings.shield == 45, "Pressing the shield button should update debug settings")

	var zoom_nearly_button: Button = ui.get_node("HFlowContainer/HBoxContainer2/CameraZoomNearly")
	zoom_nearly_button.pressed.emit()
	assert(debug_settings.camera_zoom > 1.0, "Pressing the zoom nearly button should update camera zoom")

	var create_object_button: Button = ui.get_node("HFlowContainer/CreateObjectBtn")
	create_object_button.pressed.emit()
	assert(debug_log.get_all_log_message().contains("CreateObjectBtn not migrated yet"), "Unsupported tools actions should write to debug log")

	ui_manager.close_ui(ui)
	await process_frame
	debug_settings.queue_free()
	debug_log.queue_free()
	quit()
