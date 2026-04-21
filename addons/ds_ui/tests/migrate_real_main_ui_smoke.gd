@tool
extends SceneTree

const TARGET_SCENE := "res://prefab/ui/game/Main.tscn"
const PANEL_SCRIPT_PATH := "res://src/game/ui/game/main/MainPanel.gd"
const RUNTIME_SCENE_PATH := "res://prefab/ui_gd/game/Main.tscn"


func _init() -> void:
	var packed_scene: PackedScene = load(TARGET_SCENE)
	if not _expect(packed_scene != null, "Real Main UI scene must load"):
		return
	if not _expect(FileAccess.file_exists(PANEL_SCRIPT_PATH), "Real Main panel script should exist"):
		return
	if not _expect(FileAccess.file_exists(RUNTIME_SCENE_PATH), "Real Main runtime scene should exist"):
		return

	var runtime_scene: PackedScene = load(RUNTIME_SCENE_PATH)
	if not _expect(runtime_scene != null, "Main runtime scene should load"):
		return

	var ui = runtime_scene.instantiate()
	get_root().add_child(ui)
	if not _expect(ui.has_method("initialize_ui"), "Main runtime scene should expose UiBase interface"):
		return

	ui.initialize_ui(null, {
		"ui_id": "game/Main",
		"scene_path": RUNTIME_SCENE_PATH,
		"source_scene_path": TARGET_SCENE,
		"panel_script_path": PANEL_SCRIPT_PATH,
		"layer": "middle",
		"mode": "singleton",
	}, {})
	ui.on_create_ui()
	ui.show_ui()

	if not _expect(ui.get_ui_id() == "game/Main", "Migrated Main UI should preserve its ui_id"):
		return

	var title: Label = ui.get_node("VBoxContainer/Title")
	if not _expect(title != null, "Main UI should expose title label"):
		return
	if not _expect(title.text == "Gunfire Dungeon", "Main UI should set title text through panel script"):
		return
	if not _expect(ui.visible, "Main UI should become visible when shown"):
		return

	ui.hide_ui()
	if not _expect(not ui.visible, "Main UI should hide when hide_ui is called"):
		return

	ui.destroy_ui()
	await process_frame
	quit()


func _expect(condition: bool, message: String) -> bool:
	if condition:
		return true
	push_error(message)
	quit(1)
	return false
