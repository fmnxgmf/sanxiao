@tool
extends SceneTree

const TARGET_SCENE := "res://scene/test/testUi/TestUi.tscn"
const GENERATOR_SCRIPT := preload("res://addons/ds_ui/generator/ui_generator.gd")
const UI_MANAGER_SCRIPT := preload("res://addons/ds_ui/runtime/ui_manager.gd")


func _init() -> void:
	var packed_scene: PackedScene = load(TARGET_SCENE)
	assert(packed_scene != null, "Target UI scene must load")

	var root := packed_scene.instantiate()
	root.set_meta("ui_id", "test/TestUi")
	var generator = GENERATOR_SCRIPT.new()
	var generate_result: Dictionary = generator.generate_for_scene_root(root, TARGET_SCENE)
	root.queue_free()
	assert(generate_result.get("ok", false), "Generator should succeed before runtime smoke test")

	var host := Node.new()
	host.name = "UiRuntimeHost"
	get_root().add_child(host)

	var ui_manager = UI_MANAGER_SCRIPT.new()
	host.add_child(ui_manager)
	ui_manager.initialize(host)

	var ui := ui_manager.open_ui("test/TestUi")
	assert(ui != null, "UiManager should open the generated UI by id")
	assert(ui.has_method("get_ui_id"), "Opened UI should expose the UiBase interface")
	assert(ui.get_ui_id() == "test/TestUi", "Opened UI should preserve the generated ui_id")
	assert(ui.has_method("get_ui_metadata"), "Opened UI should expose generated metadata")
	assert(ui.get_ui_metadata().get("nodes", []).size() > 0, "Opened UI should load node metadata")
	assert(ui_manager.get_open_ui_count("test/TestUi") == 1, "UiManager should record the open instance")

	ui_manager.close_ui(ui)
	await process_frame
	assert(ui_manager.get_open_ui_count("test/TestUi") == 0, "UiManager should forget closed instances")

	quit()
