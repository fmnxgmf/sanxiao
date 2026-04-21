@tool
extends SceneTree

const TARGET_SCENE := "res://prefab/ui/game/PauseMenu.tscn"
const PANEL_SCRIPT_PATH := "res://src/game/ui/game/pauseMenu/PauseMenuPanel.gd"
const RUNTIME_SCENE_PATH := "res://prefab/ui_gd/game/PauseMenu.tscn"


func _init() -> void:
	var packed_scene: PackedScene = load(TARGET_SCENE)
	if not _expect(packed_scene != null, "Real PauseMenu UI scene must load"):
		return
	if not _expect(FileAccess.file_exists(PANEL_SCRIPT_PATH), "PauseMenu panel script should exist"):
		return
	if not _expect(FileAccess.file_exists(RUNTIME_SCENE_PATH), "PauseMenu runtime scene should exist"):
		return

	var runtime_scene: PackedScene = load(RUNTIME_SCENE_PATH)
	if not _expect(runtime_scene != null, "PauseMenu runtime scene should load"):
		return

	var ui = runtime_scene.instantiate()
	get_root().add_child(ui)
	if not _expect(ui.has_method("initialize_ui"), "PauseMenu runtime scene should expose UiBase interface"):
		return

	ui.initialize_ui(null, {
		"ui_id": "game/PauseMenu",
		"scene_path": RUNTIME_SCENE_PATH,
		"source_scene_path": TARGET_SCENE,
		"panel_script_path": PANEL_SCRIPT_PATH,
		"layer": "height",
		"mode": "singleton",
	}, {})
	ui.on_create_ui()
	ui.show_ui()

	if not _expect(ui.get_ui_id() == "game/PauseMenu", "Migrated PauseMenu UI should preserve its ui_id"):
		return

	var continue_button: Button = ui.get_node("VBoxContainer/Continue")
	if not _expect(continue_button != null, "PauseMenu should expose Continue button"):
		return

	continue_button.pressed.emit()
	await process_frame
	if not _expect(not is_instance_valid(ui), "PauseMenu should destroy itself after continue action"):
		return

	quit()


func _expect(condition: bool, message: String) -> bool:
	if condition:
		return true
	push_error(message)
	quit(1)
	return false
