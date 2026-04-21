@tool
extends SceneTree

const TARGET_SCENE := "res://prefab/ui/game/Victory.tscn"
const PANEL_SCRIPT_PATH := "res://src/game/ui/game/victory/VictoryPanel.gd"
const RUNTIME_SCENE_PATH := "res://prefab/ui_gd/game/Victory.tscn"


func _init() -> void:
	var packed_scene: PackedScene = load(TARGET_SCENE)
	if not _expect(packed_scene != null, "Real Victory UI scene must load"):
		return
	if not _expect(FileAccess.file_exists(PANEL_SCRIPT_PATH), "Victory panel script should exist"):
		return
	if not _expect(FileAccess.file_exists(RUNTIME_SCENE_PATH), "Victory runtime scene should exist"):
		return

	var runtime_scene: PackedScene = load(RUNTIME_SCENE_PATH)
	if not _expect(runtime_scene != null, "Victory runtime scene should load"):
		return

	var ui = runtime_scene.instantiate()
	get_root().add_child(ui)
	if not _expect(ui.has_method("initialize_ui"), "Victory runtime scene should expose UiBase interface"):
		return

	ui.initialize_ui(null, {
		"ui_id": "game/Victory",
		"scene_path": RUNTIME_SCENE_PATH,
		"source_scene_path": TARGET_SCENE,
		"panel_script_path": PANEL_SCRIPT_PATH,
		"layer": "height",
		"mode": "singleton",
	}, {})
	ui.on_create_ui()
	ui.show_ui()

	if not _expect(ui.get_ui_id() == "game/Victory", "Migrated Victory UI should preserve its ui_id"):
		return

	var back_button: Button = ui.get_node("Button")
	if not _expect(back_button != null, "Victory should expose back button"):
		return

	back_button.pressed.emit()
	await process_frame
	if not _expect(is_instance_valid(ui), "Victory should remain open when callback is not set"):
		return

	ui.callback = Callable(ui, "hide")

	back_button.pressed.emit()
	await process_frame
	if not _expect(not is_instance_valid(ui), "Victory should destroy itself when callback is configured"):
		return

	quit()


func _expect(condition: bool, message: String) -> bool:
	if condition:
		return true
	push_error(message)
	quit(1)
	return false
