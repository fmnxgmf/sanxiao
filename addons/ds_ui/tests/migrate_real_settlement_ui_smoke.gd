@tool
extends SceneTree

const TARGET_SCENE := "res://prefab/ui/game/Settlement.tscn"
const PANEL_SCRIPT_PATH := "res://src/game/ui/game/settlement/SettlementPanel.gd"
const RUNTIME_SCENE_PATH := "res://prefab/ui_gd/game/Settlement.tscn"


func _init() -> void:
	var packed_scene: PackedScene = load(TARGET_SCENE)
	if not _expect(packed_scene != null, "Real Settlement UI scene must load"):
		return
	if not _expect(FileAccess.file_exists(PANEL_SCRIPT_PATH), "Settlement panel script should exist"):
		return
	if not _expect(FileAccess.file_exists(RUNTIME_SCENE_PATH), "Settlement runtime scene should exist"):
		return

	var runtime_scene: PackedScene = load(RUNTIME_SCENE_PATH)
	if not _expect(runtime_scene != null, "Settlement runtime scene should load"):
		return

	var ui = runtime_scene.instantiate()
	get_root().add_child(ui)
	if not _expect(ui.has_method("initialize_ui"), "Settlement runtime scene should expose UiBase interface"):
		return

	ui.initialize_ui(null, {
		"ui_id": "game/Settlement",
		"scene_path": RUNTIME_SCENE_PATH,
		"source_scene_path": TARGET_SCENE,
		"panel_script_path": PANEL_SCRIPT_PATH,
		"layer": "height",
		"mode": "singleton",
	}, {})
	ui.on_create_ui()
	ui.show_ui()

	if not _expect(ui.get_ui_id() == "game/Settlement", "Migrated Settlement UI should preserve its ui_id"):
		return

	var restart_button: Button = ui.get_node("ButtonList/Restart")
	if not _expect(restart_button != null, "Settlement should expose Restart button"):
		return

	restart_button.pressed.emit()
	await process_frame
	if not _expect(not is_instance_valid(ui), "Settlement should destroy itself after restart action"):
		return

	quit()


func _expect(condition: bool, message: String) -> bool:
	if condition:
		return true
	push_error(message)
	quit(1)
	return false
