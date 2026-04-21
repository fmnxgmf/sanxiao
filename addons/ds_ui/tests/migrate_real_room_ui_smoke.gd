@tool
extends SceneTree

const TARGET_SCENE := "res://prefab/ui/game/RoomUI.tscn"
const PANEL_SCRIPT_PATH := "res://src/game/ui/game/roomUI/RoomUIPanel.gd"
const RUNTIME_SCENE_PATH := "res://prefab/ui_gd/game/RoomUI.tscn"


func _init() -> void:
	var packed_scene: PackedScene = load(TARGET_SCENE)
	if not _expect(packed_scene != null, "Real RoomUI scene must load"):
		return
	if not _expect(FileAccess.file_exists(PANEL_SCRIPT_PATH), "RoomUI panel script should exist"):
		return
	if not _expect(FileAccess.file_exists(RUNTIME_SCENE_PATH), "RoomUI runtime scene should exist"):
		return

	var runtime_scene: PackedScene = load(RUNTIME_SCENE_PATH)
	if not _expect(runtime_scene != null, "RoomUI runtime scene should load"):
		return

	var ui = runtime_scene.instantiate()
	get_root().add_child(ui)
	if not _expect(ui.has_method("initialize_ui"), "RoomUI runtime scene should expose UiBase interface"):
		return

	ui.initialize_ui(null, {
		"ui_id": "game/RoomUI",
		"scene_path": RUNTIME_SCENE_PATH,
		"source_scene_path": TARGET_SCENE,
		"panel_script_path": PANEL_SCRIPT_PATH,
		"layer": "height",
		"mode": "singleton",
	}, {})
	ui.on_create_ui()
	ui.show_ui()

	if not _expect(ui.get_ui_id() == "game/RoomUI", "Migrated RoomUI should preserve its ui_id"):
		return

	var life_bar: Control = ui.get_node("Control/LifeBar")
	var weapon_bar: Control = ui.get_node("Control/WeaponBar")
	var room_mask: ColorRect = ui.get_node("Mask")
	if not _expect(life_bar != null, "RoomUI should expose LifeBar"):
		return
	if not _expect(weapon_bar != null, "RoomUI should expose WeaponBar"):
		return
	if not _expect(room_mask != null, "RoomUI should expose Mask"):
		return

	ui.hide_ui()
	await process_frame
	if not _expect(is_instance_valid(ui), "RoomUI should remain alive after hide"):
		return

	ui.destroy_ui()
	await process_frame
	if not _expect(not is_instance_valid(ui), "RoomUI should destroy cleanly"):
		return

	quit()


func _expect(condition: bool, message: String) -> bool:
	if condition:
		return true
	push_error(message)
	quit(1)
	return false
