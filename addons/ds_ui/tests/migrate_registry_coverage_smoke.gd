@tool
extends SceneTree

const REGISTRY_PATH := "res://addons/ds_ui/generated/ui_registry.json"


func _init() -> void:
	var raw := FileAccess.get_file_as_string(REGISTRY_PATH)
	if not _expect(raw != "", "UI registry file should be readable"):
		return

	var parsed := JSON.parse_string(raw)
	if not _expect(typeof(parsed) == TYPE_DICTIONARY, "UI registry should be valid JSON object"):
		return

	var uis: Dictionary = parsed.get("uis", {})
	if not _expect(not uis.is_empty(), "UI registry should contain ui entries"):
		return

	for ui_id in uis.keys():
		var entry: Dictionary = uis[ui_id]
		var scene_path: String = str(entry.get("scene_path", ""))
		var panel_script_path: String = str(entry.get("panel_script_path", ""))
		if not _expect(scene_path != "", "Registry entry '%s' should have scene_path" % ui_id):
			return
		if not _expect(panel_script_path != "", "Registry entry '%s' should have panel_script_path" % ui_id):
			return
		if not _expect(FileAccess.file_exists(scene_path), "Registry scene should exist: %s" % scene_path):
			return
		if not _expect(FileAccess.file_exists(panel_script_path), "Registry panel script should exist: %s" % panel_script_path):
			return

		var packed: PackedScene = load(scene_path)
		if not _expect(packed != null, "Registry scene should load: %s" % scene_path):
			return
		var ui: Node = packed.instantiate()
		get_root().add_child(ui)
		if not _expect(ui.has_method("initialize_ui"), "Registry ui should expose UiBase interface: %s" % ui_id):
			return
		ui.queue_free()
		await process_frame

	quit()


func _expect(condition: bool, message: String) -> bool:
	if condition:
		return true
	push_error(message)
	quit(1)
	return false
