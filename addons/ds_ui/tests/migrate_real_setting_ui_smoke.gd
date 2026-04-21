@tool
extends SceneTree

const TARGET_SCENE := "res://prefab/ui/game/Setting.tscn"
const PANEL_SCRIPT_PATH := "res://src/game/ui/game/setting/SettingPanel.gd"
const RUNTIME_SCENE_PATH := "res://prefab/ui_gd/game/Setting.tscn"


func _init() -> void:
	var packed_scene: PackedScene = load(TARGET_SCENE)
	if not _expect(packed_scene != null, "Real Setting UI scene must load"):
		return
	if not _expect(FileAccess.file_exists(PANEL_SCRIPT_PATH), "Setting panel script should exist"):
		return
	if not _expect(FileAccess.file_exists(RUNTIME_SCENE_PATH), "Setting runtime scene should exist"):
		return

	var runtime_scene: PackedScene = load(RUNTIME_SCENE_PATH)
	if not _expect(runtime_scene != null, "Setting runtime scene should load"):
		return

	var ui = runtime_scene.instantiate()
	get_root().add_child(ui)
	if not _expect(ui.has_method("initialize_ui"), "Setting runtime scene should expose UiBase interface"):
		return

	ui.initialize_ui(null, {
		"ui_id": "game/Setting",
		"scene_path": RUNTIME_SCENE_PATH,
		"source_scene_path": TARGET_SCENE,
		"panel_script_path": PANEL_SCRIPT_PATH,
		"layer": "height",
		"mode": "singleton",
	}, {})
	ui.on_create_ui()
	ui.show_ui()

	if not _expect(ui.get_ui_id() == "game/Setting", "Migrated Setting UI should preserve its ui_id"):
		return

	var bgm: HSlider = ui.get_node("ScrollContainer/SettingMenu/BoxContainer3/BGM")
	var back: Button = ui.get_node("ScrollContainer/SettingMenu/Back")
	if not _expect(bgm != null, "Setting should expose BGM slider"):
		return
	if not _expect(back != null, "Setting should expose Back button"):
		return

	bgm.value = 0.8
	back.pressed.emit()
	await process_frame
	if not _expect(not is_instance_valid(ui), "Setting should destroy itself after back action"):
		return

	quit()


func _expect(condition: bool, message: String) -> bool:
	if condition:
		return true
	push_error(message)
	quit(1)
	return false
