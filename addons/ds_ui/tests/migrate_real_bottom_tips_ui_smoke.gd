@tool
extends SceneTree

const TARGET_SCENE := "res://prefab/ui/game/BottomTips.tscn"
const PANEL_SCRIPT_PATH := "res://src/game/ui/game/bottomTips/BottomTipsPanel.gd"
const METADATA_PATH := "res://src/game/ui/game/bottomTips/BottomTips.ui.json"
const RUNTIME_SCENE_PATH := "res://prefab/ui_gd/game/BottomTips.tscn"
const ICON_TEXTURE_PATH := "res://resource/sprite/ui/commonIcon/Debug.png"


func _init() -> void:
	var packed_scene: PackedScene = load(TARGET_SCENE)
	if not _expect(packed_scene != null, "Real BottomTips UI scene must load"):
		return

	if not _expect(FileAccess.file_exists(PANEL_SCRIPT_PATH), "Real BottomTips panel script should be generated"):
		return
	if not _expect(FileAccess.file_exists(METADATA_PATH), "Real BottomTips metadata should be generated"):
		return
	if not _expect(FileAccess.file_exists(RUNTIME_SCENE_PATH), "A pure GDScript runtime copy should be generated"):
		return

	var metadata_text := FileAccess.get_file_as_string(METADATA_PATH)
	var metadata = JSON.parse_string(metadata_text)
	if not _expect(typeof(metadata) == TYPE_DICTIONARY, "BottomTips metadata should parse as a dictionary"):
		return

	var runtime_scene: PackedScene = load(RUNTIME_SCENE_PATH)
	if not _expect(runtime_scene != null, "BottomTips runtime scene should load"):
		return

	var ui = runtime_scene.instantiate()
	get_root().add_child(ui)
	ui.initialize_ui(null, {
		"ui_id": "game/BottomTips",
		"scene_path": RUNTIME_SCENE_PATH,
		"source_scene_path": TARGET_SCENE,
		"panel_script_path": PANEL_SCRIPT_PATH,
		"metadata_path": METADATA_PATH,
		"layer": "pop",
		"mode": "normal",
	}, metadata)
	ui.on_create_ui()
	ui.show_ui()

	if not _expect(ui != null, "BottomTips runtime scene should instantiate"):
		return
	if not _expect(ui.get_ui_id() == "game/BottomTips", "Migrated BottomTips UI should preserve its ui_id"):
		return
	if not _expect(ui.has_method("play_in_step"), "BottomTips panel should expose play_in_step"):
		return

	var icon: Texture2D = load(ICON_TEXTURE_PATH)
	if not _expect(icon != null, "BottomTips smoke test icon should load"):
		return

	var panel: Control = ui.get_node("Panel")
	var icon_node: TextureRect = ui.get_node("Panel/MarginContainer/CenterContainer/HBoxContainer/AspectRatioContainer/TextureRect")
	var label: Label = ui.get_node("Panel/MarginContainer/CenterContainer/HBoxContainer/Label")
	var initial_y := panel.position.y

	ui.play_in_step(icon, "bottom tips migrated")
	await process_frame

	if not _expect(ui.visible, "BottomTips should be visible while playing"):
		return
	if not _expect(label.text == "bottom tips migrated", "BottomTips should update the label text"):
		return
	if not _expect(icon_node.texture == icon, "BottomTips should update the icon"):
		return

	await create_timer(0.2).timeout
	if not _expect(panel.position.y < initial_y, "BottomTips panel should move upward during the intro animation"):
		return

	await create_timer(4.2).timeout
	if not _expect(not ui.visible, "BottomTips should hide itself after the animation completes"):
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
