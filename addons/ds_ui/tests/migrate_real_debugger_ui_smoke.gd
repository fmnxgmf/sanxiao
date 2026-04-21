@tool
extends SceneTree

const UI_GENERATOR := preload("res://addons/ds_ui/generator/ui_generator.gd")
const UI_MANAGER_SCRIPT := preload("res://addons/ds_ui/runtime/ui_manager.gd")
const DEBUG_SETTINGS_SCRIPT := preload("res://addons/ds_ui/runtime/debug_settings.gd")

const LOG_SCENE := "res://prefab/ui/debug/Log.tscn"
const TOOLS_SCENE := "res://prefab/ui/debug/Tools.tscn"
const DEBUGGER_SCENE := "res://prefab/ui/debug/Debugger.tscn"
const DEBUGGER_PANEL_SCRIPT_PATH := "res://src/game/ui/debug/debugger/DebuggerPanel.gd"
const DEBUGGER_RUNTIME_SCENE_PATH := "res://prefab/ui_gd/debug/Debugger.tscn"


func _init() -> void:
	var generator = UI_GENERATOR.new()
	for scene_path in [LOG_SCENE, TOOLS_SCENE, DEBUGGER_SCENE]:
		var packed_scene: PackedScene = load(scene_path)
		assert(packed_scene != null, "Scene must load before migration: %s" % scene_path)
		var root := packed_scene.instantiate()
		var result: Dictionary = generator.generate_for_scene_root(root, scene_path)
		root.queue_free()
		assert(result.get("ok", false), "GenerateUiCode should succeed for %s" % scene_path)

	assert(FileAccess.file_exists(DEBUGGER_PANEL_SCRIPT_PATH), "Debugger panel script should be generated")
	assert(FileAccess.file_exists(DEBUGGER_RUNTIME_SCENE_PATH), "Debugger runtime scene copy should be generated")

	var debug_settings = DEBUG_SETTINGS_SCRIPT.new()
	debug_settings.name = "DebugSettings"
	debug_settings.show_fps = true
	get_root().add_child(debug_settings)

	var ui_manager = UI_MANAGER_SCRIPT.new()
	get_root().add_child(ui_manager)
	ui_manager.initialize(get_root())
	ui_manager.reload_registry()

	var ui := ui_manager.open_ui("debug/Debugger")
	assert(ui != null, "UiManager should open the migrated Debugger UI")
	assert(ui.get_ui_id() == "debug/Debugger", "Migrated Debugger UI should preserve its ui_id")
	assert(not ui.is_panel_open(), "Debugger panel should start closed")

	var hover_button: Button = ui.get_node("HoverButton")
	hover_button.pressed.emit()
	assert(ui.is_panel_open(), "Pressing the hover button should open the panel")

	var bg: Control = ui.get_node("Bg")
	var tab: TabContainer = ui.get_node("Bg/Tab")
	assert(bg.visible, "Opening the debugger should show the panel background")
	assert(tab.get_tab_title(0) == "日志", "Debugger should relabel the log tab")
	assert(tab.get_tab_title(1) == "工具", "Debugger should relabel the tools tab")

	var fps_label: Label = ui.get_node("Fps")
	assert(fps_label.visible, "Debugger should respect the current FPS visibility setting")

	var nested_log = ui.get_node("Bg/Tab/MarginContainer/Log")
	var nested_tools = ui.get_node("Bg/Tab/MarginContainer2/Tools")
	assert(nested_log.has_method("get_ui_id") and nested_log.get_ui_id() == "debug/Log", "Debugger should embed migrated Log UI")
	assert(nested_tools.has_method("get_ui_id") and nested_tools.get_ui_id() == "debug/Tools", "Debugger should embed migrated Tools UI")
	assert(nested_log.has_method("get_parent_ui") and nested_log.get_parent_ui() == ui, "Embedded Log UI should record Debugger as its parent")
	assert(nested_tools.has_method("get_parent_ui") and nested_tools.get_parent_ui() == ui, "Embedded Tools UI should record Debugger as its parent")
	assert(ui.has_method("get_child_uis") and ui.get_child_uis().size() == 2, "Debugger should register both embedded child UIs")
	assert(ui_manager.get_open_ui_count("debug/Log") == 1, "Embedded Log UI should be tracked by UiManager")
	assert(ui_manager.get_open_ui_count("debug/Tools") == 1, "Embedded Tools UI should be tracked by UiManager")

	var close_button: Button = ui.get_node("Bg/Close")
	close_button.pressed.emit()
	assert(not ui.is_panel_open(), "Pressing close should hide the debugger panel")
	assert(not bg.visible, "Closing the debugger should hide the panel background")
	assert(hover_button.visible, "Closing the debugger should restore the hover button")

	ui_manager.close_ui(ui)
	await process_frame
	assert(ui_manager.get_open_ui_count("debug/Debugger") == 0, "Closing Debugger should remove it from UiManager tracking")
	assert(ui_manager.get_open_ui_count("debug/Log") == 0, "Closing Debugger should destroy embedded Log UI")
	assert(ui_manager.get_open_ui_count("debug/Tools") == 0, "Closing Debugger should destroy embedded Tools UI")
	debug_settings.queue_free()
	quit()
