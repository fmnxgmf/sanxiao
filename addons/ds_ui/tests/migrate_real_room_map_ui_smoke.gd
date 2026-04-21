@tool
extends SceneTree

const TARGET_SCENE := "res://prefab/ui/game/RoomMap.tscn"
const PANEL_SCRIPT_PATH := "res://src/game/ui/game/roomMap/RoomMapPanel.gd"
const RUNTIME_SCENE_PATH := "res://prefab/ui_gd/game/RoomMap.tscn"


func _init() -> void:
	var packed_scene: PackedScene = load(TARGET_SCENE)
	if not _expect(packed_scene != null, "Real RoomMap scene must load"):
		return
	if not _expect(FileAccess.file_exists(PANEL_SCRIPT_PATH), "RoomMap panel script should exist"):
		return
	if not _expect(FileAccess.file_exists(RUNTIME_SCENE_PATH), "RoomMap runtime scene should exist"):
		return

	var runtime_scene: PackedScene = load(RUNTIME_SCENE_PATH)
	if not _expect(runtime_scene != null, "RoomMap runtime scene should load"):
		return

	var ui = runtime_scene.instantiate()
	get_root().add_child(ui)
	if not _expect(ui.has_method("initialize_ui"), "RoomMap runtime scene should expose UiBase interface"):
		return

	ui.initialize_ui(null, {
		"ui_id": "game/RoomMap",
		"scene_path": RUNTIME_SCENE_PATH,
		"source_scene_path": TARGET_SCENE,
		"panel_script_path": PANEL_SCRIPT_PATH,
		"layer": "height",
		"mode": "singleton",
	}, {})
	ui.on_create_ui()
	ui.show_ui()

	if not _expect(ui.get_ui_id() == "game/RoomMap", "Migrated RoomMap should preserve its ui_id"):
		return

	var draw_container: TextureRect = ui.get_node("MapBar/DrawContainer")
	var root: Node2D = ui.get_node("MapBar/DrawContainer/Root")
	var joystick_mark: Control = ui.get_node("MagnifyMapBar/JoystickMark")
	if not _expect(draw_container != null, "RoomMap should expose DrawContainer"):
		return
	if not _expect(root != null, "RoomMap should expose map root"):
		return
	if not _expect(joystick_mark != null, "RoomMap should expose JoystickMark"):
		return

	ui.hide_ui()
	await process_frame
	if not _expect(is_instance_valid(ui), "RoomMap should remain alive after hide"):
		return

	ui.destroy_ui()
	await process_frame
	if not _expect(not is_instance_valid(ui), "RoomMap should destroy cleanly"):
		return

	quit()


func _expect(condition: bool, message: String) -> bool:
	if condition:
		return true
	push_error(message)
	quit(1)
	return false
