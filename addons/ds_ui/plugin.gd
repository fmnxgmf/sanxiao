@tool
extends EditorPlugin

const MENU_ITEM := "DsUi/Generate Current UI"
const UI_GENERATOR := preload("res://addons/ds_ui/generator/ui_generator.gd")


func _enter_tree() -> void:
	add_tool_menu_item(MENU_ITEM, Callable(self, "_on_menu_pressed"))


func _exit_tree() -> void:
	if has_tool_menu_item(MENU_ITEM):
		remove_tool_menu_item(MENU_ITEM)


func _on_menu_pressed() -> void:
	var generator = UI_GENERATOR.new()
	var result: Dictionary = generator.generate_from_editor(get_editor_interface())
	if not result.get("ok", false):
		push_error("DsUi GenerateUiCode failed: %s" % result.get("message", "unknown error"))
		return

	var summary := "DsUi generated %s" % result.get("ui_id", "current UI")
	var warnings: Array = result.get("warnings", [])
	if warnings.is_empty():
		print(summary)
	else:
		push_warning("%s. %s" % [summary, " ".join(warnings)])
