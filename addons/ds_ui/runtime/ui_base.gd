@tool
extends Control

var _ui_manager: Node = null
var _ui_entry: Dictionary = {}
var _ui_metadata: Dictionary = {}
var _ui_open := false
var _parent_ui: Node = null
var _child_uis: Array = []
var _ui_initialized := false


func initialize_ui(ui_manager: Node, ui_entry: Dictionary, ui_metadata: Dictionary) -> void:
	_ui_manager = ui_manager
	_ui_entry = ui_entry.duplicate(true)
	_ui_metadata = ui_metadata.duplicate(true)
	_ui_initialized = true
	set_meta("ui_id", get_ui_id())


func get_ui_id() -> String:
	if has_method("_get_generated_ui_id"):
		return str(call("_get_generated_ui_id"))
	if has_meta("ui_id"):
		return str(get_meta("ui_id"))
	return str(_ui_entry.get("ui_id", ""))


func get_ui_entry() -> Dictionary:
	return _ui_entry.duplicate(true)


func get_ui_metadata() -> Dictionary:
	return _ui_metadata.duplicate(true)


func is_ui_initialized() -> bool:
	return _ui_initialized


func set_parent_ui(parent_ui: Node) -> void:
	_parent_ui = parent_ui


func get_parent_ui() -> Node:
	return _parent_ui


func register_child_ui(child_ui: Node) -> void:
	if child_ui == null:
		return
	if _child_uis.has(child_ui):
		return
	_child_uis.append(child_ui)


func unregister_child_ui(child_ui: Node) -> void:
	_child_uis.erase(child_ui)


func get_child_uis() -> Array:
	return _child_uis.duplicate()


func get_node_metadata() -> Array:
	return _ui_metadata.get("nodes", [])


func get_node_by_metadata_key(node_key: String) -> Node:
	for node_info in get_node_metadata():
		if str(node_info.get("key", "")) != node_key:
			continue
		var path := str(node_info.get("path", ""))
		if path == ".":
			return self
		if has_node(path):
			return get_node(path)
	return null


func get_ui_node(path: NodePath) -> Node:
	return get_node_or_null(path)


func get_ui_node_as(path: NodePath, expected_type: StringName = &"") -> Node:
	var node := get_node_or_null(path)
	if node == null:
		return null
	if expected_type != &"" and not node.is_class(expected_type):
		return null
	return node


func require_ui_node(path: NodePath) -> Node:
	var node := get_node_or_null(path)
	if node == null:
		push_warning("Missing UI node at path '%s' for ui_id '%s'." % [str(path), get_ui_id()])
	return node


func find_runtime_service(service_name: String) -> Node:
	if not is_inside_tree():
		return null
	var tree := get_tree()
	if tree == null:
		return null
	var root := tree.root
	if root == null:
		return null

	var init_service := root.get_node_or_null("InitUiManager/%s" % service_name)
	if init_service != null:
		return init_service
	var root_service := root.get_node_or_null(service_name)
	if root_service != null:
		return root_service
	return null


func connect_if_needed(signal_source: Object, signal_name: StringName, callable: Callable, flags: int = 0) -> void:
	if signal_source == null:
		return
	if not signal_source.has_signal(signal_name):
		return
	if signal_source.is_connected(signal_name, callable):
		return
	signal_source.connect(signal_name, callable, flags)


func disconnect_if_needed(signal_source: Object, signal_name: StringName, callable: Callable) -> void:
	if signal_source == null:
		return
	if not signal_source.has_signal(signal_name):
		return
	if signal_source.is_connected(signal_name, callable):
		signal_source.disconnect(signal_name, callable)


func show_ui() -> void:
	if _ui_open:
		return
	_ui_open = true
	visible = true
	on_show_ui()
	for child_ui in _child_uis:
		if child_ui != null and is_instance_valid(child_ui) and child_ui.has_method("show_ui"):
			child_ui.show_ui()


func hide_ui() -> void:
	if not _ui_open:
		return
	_ui_open = false
	visible = false
	on_hide_ui()
	for child_ui in _child_uis:
		if child_ui != null and is_instance_valid(child_ui) and child_ui.has_method("hide_ui"):
			child_ui.hide_ui()


func destroy_ui() -> void:
	var children := _child_uis.duplicate()
	hide_ui()
	for child_ui in children:
		if child_ui != null and is_instance_valid(child_ui) and child_ui.has_method("destroy_ui"):
			child_ui.destroy_ui()
	_child_uis.clear()
	if _parent_ui != null and is_instance_valid(_parent_ui) and _parent_ui.has_method("unregister_child_ui"):
		_parent_ui.unregister_child_ui(self)
	_parent_ui = null
	on_destroy_ui()
	queue_free()


func is_ui_open() -> bool:
	return _ui_open


func on_create_ui() -> void:
	pass


func on_show_ui() -> void:
	pass


func on_hide_ui() -> void:
	pass


func on_destroy_ui() -> void:
	pass
