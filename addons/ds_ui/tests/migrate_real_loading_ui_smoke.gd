@tool
extends SceneTree

const TARGET_SCENE := "res://prefab/ui/game/Loading.tscn"
const PANEL_SCRIPT_PATH := "res://src/game/ui/game/loading/LoadingPanel.gd"
const METADATA_PATH := "res://src/game/ui/game/loading/Loading.ui.json"
const RUNTIME_SCENE_PATH := "res://prefab/ui_gd/game/Loading.tscn"


func _init() -> void:
	var packed_scene: PackedScene = load(TARGET_SCENE)
	if not _expect(packed_scene != null, "Real Loading UI scene must load"):
		return
	if not _expect(FileAccess.file_exists(PANEL_SCRIPT_PATH), "Real Loading panel script should exist"):
		return
	if not _expect(FileAccess.file_exists(METADATA_PATH), "Real Loading metadata should exist"):
		return
	if not _expect(FileAccess.file_exists(RUNTIME_SCENE_PATH), "Real Loading runtime scene should exist"):
		return

	var metadata_text := FileAccess.get_file_as_string(METADATA_PATH)
	var metadata = JSON.parse_string(metadata_text)
	if not _expect(typeof(metadata) == TYPE_DICTIONARY, "Loading metadata should parse as a dictionary"):
		return

	var runtime_scene: PackedScene = load(RUNTIME_SCENE_PATH)
	if not _expect(runtime_scene != null, "Loading runtime scene should load"):
		return

	var ui = runtime_scene.instantiate()
	get_root().add_child(ui)
	ui.initialize_ui(null, {
		"ui_id": "game/Loading",
		"scene_path": RUNTIME_SCENE_PATH,
		"source_scene_path": TARGET_SCENE,
		"panel_script_path": PANEL_SCRIPT_PATH,
		"metadata_path": METADATA_PATH,
		"layer": "middle",
		"mode": "singleton",
	}, metadata)
	ui.on_create_ui()
	ui.show_ui()

	if not _expect(ui.get_ui_id() == "game/Loading", "Migrated Loading UI should preserve its ui_id"):
		return

	var label: Label = ui.get_node("Label")
	if not _expect(label.text == "loading...", "Loading UI should preserve the default loading text"):
		return
	if not _expect(ui.visible, "Loading UI should become visible when shown"):
		return

	ui.hide_ui()
	if not _expect(not ui.visible, "Loading UI should hide when hide_ui is called"):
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
