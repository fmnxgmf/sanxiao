@tool
extends Node

const UI_REGISTRY := preload("res://addons/ds_ui/runtime/ui_registry.gd")
const LAYER_ORDER := {
	"bottom": 5,
	"middle": 15,
	"height": 25,
	"pop": 35,
}

var _registry := UI_REGISTRY.new()
var _initialized := false
var _host_root: Node = null
var _layers: Dictionary = {}
var _open_uis: Dictionary = {}


func initialize(host_root: Node = null) -> void:
	if _initialized:
		return

	_host_root = host_root if host_root != null else get_tree().root
	_registry.reload()
	_ensure_layers()
	_initialized = true


func reload_registry() -> void:
	_registry.reload()


func open_ui(ui_id: String) -> Node:
	if not _initialized:
		initialize()

	var entry := _registry.get_entry(ui_id)
	if entry.is_empty():
		push_error("UiManager could not find ui_id '%s' in the generated registry." % ui_id)
		return null

	var scene_path := str(entry.get("scene_path", ""))
	if scene_path.is_empty():
		push_error("UiManager entry '%s' is missing a scene path." % ui_id)
		return null

	var mode := str(entry.get("mode", "normal")).to_lower()
	if mode == "singleton":
		var existing_instances := get_open_instances(ui_id)
		if not existing_instances.is_empty():
			var existing_ui: Node = existing_instances[0]
			if existing_ui != null and is_instance_valid(existing_ui):
				if existing_ui.has_method("show_ui"):
					existing_ui.show_ui()
				return existing_ui

	var packed_scene: PackedScene = load(scene_path)
	if packed_scene == null:
		push_error("UiManager failed to load scene '%s' for ui_id '%s'." % [scene_path, ui_id])
		return null

	var ui := packed_scene.instantiate()
	if ui == null or not ui is Control:
		push_error("UiManager scene '%s' did not instantiate a Control root." % scene_path)
		return null

	if not _apply_panel_script(ui, str(entry.get("panel_script_path", ""))):
		return null

	if not ui.has_method("initialize_ui") or not ui.has_method("show_ui"):
		push_error("UiManager scene '%s' did not produce a UiBase-compatible instance." % scene_path)
		return null

	var metadata := _registry.get_metadata(ui_id)
	var layer_name := str(entry.get("layer", "middle"))
	var layer := _get_layer(layer_name)
	layer.add_child(ui)

	ui.visible = false
	ui.initialize_ui(self, entry, metadata)
	ui.on_create_ui()
	_initialize_embedded_child_uis(ui, ui)
	ui.show_ui()
	_record_ui(ui_id, ui)
	ui.tree_exited.connect(_on_ui_tree_exited.bind(ui_id, ui), CONNECT_ONE_SHOT)
	return ui


func close_ui(ui: Node) -> void:
	if ui == null:
		return
	if ui.has_method("destroy_ui"):
		ui.destroy_ui()
	else:
		ui.queue_free()


func close_ui_by_id(ui_id: String) -> void:
	var instances := get_open_instances(ui_id)
	for ui in instances:
		close_ui(ui)


func hide_ui_by_id(ui_id: String) -> void:
	var instances := get_open_instances(ui_id)
	for ui in instances:
		hide_ui(ui)


func hide_ui(ui: Node) -> void:
	if ui == null:
		return
	if ui.has_method("hide_ui"):
		ui.hide_ui()
	else:
		ui.hide()


func get_open_ui_count(ui_id: String) -> int:
	return _open_uis.get(ui_id, []).size()


func get_open_instances(ui_id: String) -> Array:
	return _open_uis.get(ui_id, []).duplicate()


func get_layer_node(layer_name: String) -> CanvasLayer:
	return _get_layer(layer_name)


func _initialize_embedded_child_uis(current_node: Node, owner_ui: Node) -> void:
	for child in current_node.get_children():
		if not child is Node:
			continue
		if _is_embedded_ui(child):
			_initialize_embedded_ui(child, owner_ui)
			_initialize_embedded_child_uis(child, child)
		else:
			_initialize_embedded_child_uis(child, owner_ui)


func _initialize_embedded_ui(child_ui: Node, parent_ui: Node) -> void:
	if child_ui == parent_ui:
		return
	if child_ui.has_method("is_ui_initialized") and child_ui.is_ui_initialized():
		return

	var child_ui_id := ""
	if child_ui.has_method("get_ui_id"):
		child_ui_id = str(child_ui.get_ui_id())
	var entry := {}
	if not child_ui_id.is_empty():
		entry = _registry.get_entry(child_ui_id)
	var metadata := {}
	if not child_ui_id.is_empty():
		metadata = _registry.get_metadata(child_ui_id)

	child_ui.visible = false
	child_ui.initialize_ui(self, entry, metadata)
	if child_ui.has_method("set_parent_ui"):
		child_ui.set_parent_ui(parent_ui)
	if parent_ui.has_method("register_child_ui"):
		parent_ui.register_child_ui(child_ui)
	child_ui.on_create_ui()
	if not child_ui_id.is_empty():
		_record_ui(child_ui_id, child_ui)
		child_ui.tree_exited.connect(_on_ui_tree_exited.bind(child_ui_id, child_ui), CONNECT_ONE_SHOT)


func _is_embedded_ui(node: Node) -> bool:
	return node != null and node.has_method("initialize_ui") and node.has_method("get_ui_id") and node.has_method("show_ui")


func _apply_panel_script(ui: Node, panel_script_path: String) -> bool:
	if panel_script_path.is_empty():
		return true
	if not ResourceLoader.exists(panel_script_path):
		push_error("UiManager could not load panel script '%s'." % panel_script_path)
		return false

	var desired_script: Script = load(panel_script_path)
	if desired_script == null:
		push_error("UiManager failed to instantiate panel script '%s'." % panel_script_path)
		return false

	var current_script := ui.get_script()
	if current_script == null or (current_script is Script and current_script.resource_path != panel_script_path):
		ui.set_script(desired_script)
	return true


func _ensure_layers() -> void:
	for layer_name in LAYER_ORDER.keys():
		_get_layer(layer_name)


func _get_layer(layer_name: String) -> CanvasLayer:
	var normalized := layer_name.to_lower()
	if _layers.has(normalized):
		return _layers[normalized]

	var layer := CanvasLayer.new()
	layer.name = "%sLayer" % normalized.capitalize()
	layer.layer = int(LAYER_ORDER.get(normalized, 15))
	_attach_layer_safe(layer)
	_layers[normalized] = layer
	return layer


func _attach_layer_safe(layer: CanvasLayer) -> void:
	if layer == null or _host_root == null:
		return
	if layer.get_parent() == _host_root:
		return
	# During some startup paths, parent is still building children and direct add_child fails.
	# Defer as a safe fallback to avoid "Parent node is busy setting up children".
	if _host_root.is_inside_tree() and not _host_root.is_node_ready():
		_host_root.call_deferred("add_child", layer)
		return
	_host_root.add_child(layer)


func _record_ui(ui_id: String, ui: Node) -> void:
	var items: Array = _open_uis.get(ui_id, [])
	items.append(ui)
	_open_uis[ui_id] = items


func _on_ui_tree_exited(ui_id: String, ui: Node) -> void:
	if not _open_uis.has(ui_id):
		return

	var items: Array = _open_uis[ui_id]
	items.erase(ui)
	if items.is_empty():
		_open_uis.erase(ui_id)
	else:
		_open_uis[ui_id] = items
