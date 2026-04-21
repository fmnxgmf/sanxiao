@tool
extends SceneTree

const TARGET_SCENE := "res://scene/test/testUi/TestUi.tscn"
const GENERATOR_SCRIPT := preload("res://addons/ds_ui/generator/ui_generator.gd")
const UI_MANAGER_SCRIPT := preload("res://addons/ds_ui/runtime/ui_manager.gd")


func _init() -> void:
	var packed_scene: PackedScene = load(TARGET_SCENE)
	assert(packed_scene != null, "Policy smoke scene must load")

	var root := packed_scene.instantiate()
	root.set_meta("ui_id", "test/TestUiSingleton")
	root.set_meta("ui_mode", "singleton")
	root.set_meta("ui_layer", "pop")
	var generator = GENERATOR_SCRIPT.new()
	var generate_result: Dictionary = generator.generate_for_scene_root(root, TARGET_SCENE)
	root.queue_free()
	assert(generate_result.get("ok", false), "Generator should succeed before manager policy smoke test")

	var host := Node.new()
	host.name = "UiRuntimeHost"
	get_root().add_child(host)

	var ui_manager = UI_MANAGER_SCRIPT.new()
	host.add_child(ui_manager)
	ui_manager.initialize(host)
	ui_manager.reload_registry()

	var first_ui := ui_manager.open_ui("test/TestUiSingleton")
	assert(first_ui != null, "UiManager should open the singleton UI")
	assert(first_ui.get_parent().name == "PopLayer", "Singleton UI should be added to the configured layer")
	assert(ui_manager.get_open_ui_count("test/TestUiSingleton") == 1, "Singleton UI should record one open instance")

	var second_ui := ui_manager.open_ui("test/TestUiSingleton")
	assert(second_ui == first_ui, "Singleton UI should reuse the existing open instance")
	assert(ui_manager.get_open_ui_count("test/TestUiSingleton") == 1, "Singleton UI should still have one open instance")

	ui_manager.hide_ui_by_id("test/TestUiSingleton")
	assert(first_ui.has_method("is_ui_open") and not first_ui.is_ui_open(), "hide_ui_by_id should hide the singleton instance")

	var reopened_ui := ui_manager.open_ui("test/TestUiSingleton")
	assert(reopened_ui == first_ui, "Reopening a hidden singleton should reuse the existing instance")
	assert(reopened_ui.is_ui_open(), "Reopening a hidden singleton should show the existing instance again")

	ui_manager.close_ui_by_id("test/TestUiSingleton")
	await process_frame
	assert(ui_manager.get_open_ui_count("test/TestUiSingleton") == 0, "close_ui_by_id should close all instances for the ui_id")

	quit()
