@tool
extends SceneTree

const TARGET_SCENE := "res://prefab/ui/game/PartTips.tscn"
const PANEL_SCRIPT_PATH := "res://src/game/ui/game/partTips/PartTipsPanel.gd"
const RUNTIME_SCENE_PATH := "res://prefab/ui_gd/game/PartTips.tscn"


func _init() -> void:
	var packed_scene: PackedScene = load(TARGET_SCENE)
	if not _expect(packed_scene != null, "Real PartTips UI scene must load"):
		return
	if not _expect(FileAccess.file_exists(PANEL_SCRIPT_PATH), "PartTips panel script should exist"):
		return
	if not _expect(FileAccess.file_exists(RUNTIME_SCENE_PATH), "PartTips runtime scene should exist"):
		return

	var runtime_scene: PackedScene = load(RUNTIME_SCENE_PATH)
	if not _expect(runtime_scene != null, "PartTips runtime scene should load"):
		return

	var ui = runtime_scene.instantiate()
	get_root().add_child(ui)
	if not _expect(ui.has_method("initialize_ui"), "PartTips runtime scene should expose UiBase interface"):
		return

	ui.initialize_ui(null, {
		"ui_id": "game/PartTips",
		"scene_path": RUNTIME_SCENE_PATH,
		"source_scene_path": TARGET_SCENE,
		"panel_script_path": PANEL_SCRIPT_PATH,
		"layer": "height",
		"mode": "singleton",
	}, {})
	ui.on_create_ui()
	ui.show_ui()

	if not _expect(ui.get_ui_id() == "game/PartTips", "Migrated PartTips UI should preserve its ui_id"):
		return

	var panel_root: PanelContainer = ui.get_node("PanelRoot")
	var text: RichTextLabel = ui.get_node("PanelRoot/MarginContainer/Text")
	if not _expect(panel_root != null, "PartTips should expose PanelRoot"):
		return
	if not _expect(text != null, "PartTips should expose text label"):
		return

	ui.hide_ui()
	await process_frame
	if not _expect(is_instance_valid(ui), "PartTips should remain alive after hide"):
		return
	if not _expect(not ui.visible, "PartTips should become hidden after hide"):
		return

	ui.destroy_ui()
	await process_frame
	if not _expect(not is_instance_valid(ui), "PartTips should destroy cleanly"):
		return

	quit()


func _expect(condition: bool, message: String) -> bool:
	if condition:
		return true
	push_error(message)
	quit(1)
	return false
