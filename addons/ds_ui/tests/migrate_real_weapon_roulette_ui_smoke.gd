@tool
extends SceneTree

const TARGET_SCENE := "res://prefab/ui/game/WeaponRoulette.tscn"
const PANEL_SCRIPT_PATH := "res://src/game/ui/game/weaponRoulette/WeaponRoulettePanel.gd"
const SLOT_SCRIPT_PATH := "res://src/game/ui/game/weaponRoulette/WeaponSlot.gd"
const RUNTIME_SCENE_PATH := "res://prefab/ui_gd/game/WeaponRoulette.tscn"


func _init() -> void:
	var packed_scene: PackedScene = load(TARGET_SCENE)
	if not _expect(packed_scene != null, "Real WeaponRoulette scene must load"):
		return
	if not _expect(FileAccess.file_exists(PANEL_SCRIPT_PATH), "WeaponRoulette panel script should exist"):
		return
	if not _expect(FileAccess.file_exists(SLOT_SCRIPT_PATH), "WeaponSlot script should exist"):
		return
	if not _expect(FileAccess.file_exists(RUNTIME_SCENE_PATH), "WeaponRoulette runtime scene should exist"):
		return

	var runtime_scene: PackedScene = load(RUNTIME_SCENE_PATH)
	if not _expect(runtime_scene != null, "WeaponRoulette runtime scene should load"):
		return

	var ui = runtime_scene.instantiate()
	get_root().add_child(ui)
	if not _expect(ui.has_method("initialize_ui"), "WeaponRoulette runtime scene should expose UiBase interface"):
		return

	ui.initialize_ui(null, {
		"ui_id": "game/WeaponRoulette",
		"scene_path": RUNTIME_SCENE_PATH,
		"source_scene_path": TARGET_SCENE,
		"panel_script_path": PANEL_SCRIPT_PATH,
		"layer": "height",
		"mode": "singleton",
	}, {})
	ui.on_create_ui()
	ui.show_ui()

	if not _expect(ui.get_ui_id() == "game/WeaponRoulette", "Migrated WeaponRoulette should preserve its ui_id"):
		return

	var root: Control = ui.get_node("Root")
	var slot_node: Node2D = ui.get_node("Root/RouletteBg/WeaponSlotNode")
	var page_label: Label = ui.get_node("Root/UpBar/PageLabel")
	if not _expect(root != null, "WeaponRoulette should expose root node"):
		return
	if not _expect(slot_node != null, "WeaponRoulette should expose slot node"):
		return
	if not _expect(page_label != null, "WeaponRoulette should expose page label"):
		return

	ui.hide_ui()
	await process_frame
	if not _expect(is_instance_valid(ui), "WeaponRoulette should remain alive after hide"):
		return

	ui.destroy_ui()
	await process_frame
	if not _expect(not is_instance_valid(ui), "WeaponRoulette should destroy cleanly"):
		return

	quit()


func _expect(condition: bool, message: String) -> bool:
	if condition:
		return true
	push_error(message)
	quit(1)
	return false
