@tool
extends SceneTree

const TARGET_SCENE := "res://scene/test/testUi/TestUi.tscn"
const GENERATOR_SCRIPT := preload("res://addons/ds_ui/generator/ui_generator.gd")
const REGISTRY_PATH := "res://addons/ds_ui/generated/ui_registry.json"
const PANEL_SCRIPT_PATH := "res://src/game/ui/test/testUi/TestUiPanel.gd"
const METADATA_PATH := "res://src/game/ui/test/testUi/TestUi.ui.json"


func _init() -> void:
	_cleanup_outputs()

	var packed_scene: PackedScene = load(TARGET_SCENE)
	assert(packed_scene != null, "Target UI scene must load")

	var root := packed_scene.instantiate()
	root.set_meta("ui_id", "test/TestUi")
	var generator = GENERATOR_SCRIPT.new()
	var result: Dictionary = generator.generate_for_scene_root(root, TARGET_SCENE)
	root.queue_free()

	assert(result.get("ok", false), "GenerateUiCode should succeed for the smoke scene")
	assert(FileAccess.file_exists(REGISTRY_PATH), "Registry file should be created")
	assert(FileAccess.file_exists(PANEL_SCRIPT_PATH), "Panel script should be created")
	assert(FileAccess.file_exists(METADATA_PATH), "Metadata file should be created")

	var registry_text := FileAccess.get_file_as_string(REGISTRY_PATH)
	assert(registry_text.contains("\"test/TestUi\""), "Registry should contain the smoke UI id")
	assert(registry_text.contains(PANEL_SCRIPT_PATH), "Registry should record the panel script path")

	var metadata_text := FileAccess.get_file_as_string(METADATA_PATH)
	assert(metadata_text.contains("\"GridContainer\""), "Metadata should include child node names")
	assert(metadata_text.contains("\"Button18\""), "Metadata should include nested node names")

	quit()


func _cleanup_outputs() -> void:
	for path in [REGISTRY_PATH, PANEL_SCRIPT_PATH, METADATA_PATH]:
		var absolute_path := ProjectSettings.globalize_path(path)
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(absolute_path)
