@tool
extends SceneTree

const TARGET_SCENE := "res://prefab/ui/game/PartPackUI.tscn"
const PANEL_SCRIPT_PATH := "res://src/game/ui/game/partPackUI/PartPackUIPanel.gd"
const RUNTIME_SCENE_PATH := "res://prefab/ui_gd/game/PartPackUI.tscn"


func _init() -> void:
	var packed_scene: PackedScene = load(TARGET_SCENE)
	if not _expect(packed_scene != null, "Real PartPackUI scene must load"):
		return
	if not _expect(FileAccess.file_exists(PANEL_SCRIPT_PATH), "PartPackUI panel script should exist"):
		return
	if not _expect(FileAccess.file_exists(RUNTIME_SCENE_PATH), "PartPackUI runtime scene should exist"):
		return

	var runtime_scene: PackedScene = load(RUNTIME_SCENE_PATH)
	if not _expect(runtime_scene != null, "PartPackUI runtime scene should load"):
		return

	var ui = runtime_scene.instantiate()
	get_root().add_child(ui)
	if not _expect(ui.has_method("initialize_ui"), "PartPackUI runtime scene should expose UiBase interface"):
		return

	ui.initialize_ui(null, {
		"ui_id": "game/PartPackUI",
		"scene_path": RUNTIME_SCENE_PATH,
		"source_scene_path": TARGET_SCENE,
		"panel_script_path": PANEL_SCRIPT_PATH,
		"layer": "height",
		"mode": "singleton",
	}, {})
	ui.on_create_ui()
	ui.show_ui()

	if not _expect(ui.get_ui_id() == "game/PartPackUI", "Migrated PartPackUI should preserve its ui_id"):
		return

	var part_item: Node = ui.get_node("VBoxContainer/PartBg/PartPackItem")
	var weapon_item: NinePatchRect = ui.get_node("VBoxContainer/WeaponBg/VBoxContainer/WeaponItem")
	if not _expect(part_item != null, "PartPackUI should expose PartPackItem"):
		return
	if not _expect(weapon_item != null, "PartPackUI should expose WeaponItem"):
		return

	ui.hide_ui()
	await process_frame
	if not _expect(is_instance_valid(ui), "PartPackUI should remain alive after hide"):
		return
	if not _expect(not ui.visible, "PartPackUI should be hidden after hide"):
		return

	ui.destroy_ui()
	await process_frame
	if not _expect(not is_instance_valid(ui), "PartPackUI should destroy cleanly"):
		return

	quit()


func _expect(condition: bool, message: String) -> bool:
	if condition:
		return true
	push_error(message)
	quit(1)
	return false
