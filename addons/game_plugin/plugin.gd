@tool
extends EditorPlugin

const MENU_ITEM := "Game Plugin (GDScript Skeleton)"
const PLUGIN_NAME := "Tools"


func _enter_tree() -> void:
	add_tool_menu_item(MENU_ITEM, Callable(self, "_on_menu_pressed"))


func _exit_tree() -> void:
	if has_tool_menu_item(MENU_ITEM):
		remove_tool_menu_item(MENU_ITEM)


func _has_main_screen() -> bool:
	return true


func _get_plugin_name() -> String:
	return PLUGIN_NAME


func _make_visible(visible: bool) -> void:
	# Placeholder until the editor tools UI is ported from C#.
	pass


func _on_menu_pressed() -> void:
	push_warning("Game plugin GDScript skeleton loaded. Editor tooling migration is not wired yet.")
