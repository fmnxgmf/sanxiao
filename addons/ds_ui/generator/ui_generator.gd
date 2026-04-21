@tool
extends RefCounted

const UI_PREFAB_DIR := "res://prefab/ui/"
const UI_RUNTIME_SCENE_DIR := "res://prefab/ui_gd/"
const UI_SOURCE_DIR := "res://src/game/ui/"
const REGISTRY_PATH := "res://addons/ds_ui/generated/ui_registry.json"


func generate_from_editor(editor_interface: EditorInterface) -> Dictionary:
	if editor_interface == null:
		return _failure("EditorInterface is not available.")

	var root := editor_interface.get_edited_scene_root()
	if root == null:
		return _failure("No edited scene is open.")

	var scene_path := root.scene_file_path
	if scene_path.is_empty():
		return _failure("The current scene must be saved before GenerateUiCode can run.")

	return generate_for_scene_root(root, scene_path)


func generate_for_scene_root(root: Node, scene_path: String) -> Dictionary:
	if root == null:
		return _failure("Cannot generate UI metadata for a null scene root.")
	if scene_path.is_empty():
		return _failure("Scene path is required for GenerateUiCode.")
	if not _is_migratable_ui(root, scene_path):
		return _failure("The current scene is not recognized as a migratable UI scene.")

	var ui_id := _resolve_ui_id(root, scene_path)
	var ui_name := ui_id.get_file()
	var ui_subdir := ui_id.get_base_dir()
	var code_dir := UI_SOURCE_DIR.path_join(_to_lower_camel(ui_name))
	if not ui_subdir.is_empty() and ui_subdir != ".":
		code_dir = UI_SOURCE_DIR.path_join(ui_subdir).path_join(_to_lower_camel(ui_name))

	var panel_script_path := code_dir.path_join("%sPanel.gd" % ui_name)
	var metadata_path := code_dir.path_join("%s.ui.json" % ui_name)
	var runtime_scene_path := _resolve_runtime_scene_path(scene_path)
	var duplicate_names: Array[String] = []
	var nodes := _collect_node_metadata(root, duplicate_names)
	var registry_entry := {
		"ui_id": ui_id,
		"scene_path": runtime_scene_path,
		"source_scene_path": scene_path,
		"panel_script_path": panel_script_path,
		"metadata_path": metadata_path,
		"layer": _extract_layer(root),
		"mode": _extract_mode(root),
		"root_name": root.name,
		"generated_at": Time.get_datetime_string_from_system(true, true),
	}
	var metadata := {
		"ui_id": ui_id,
		"scene_path": scene_path,
		"runtime_scene_path": runtime_scene_path,
		"panel_script_path": panel_script_path,
		"metadata_path": metadata_path,
		"root_name": root.name,
		"root_type": root.get_class(),
		"legacy_root_script_path": _get_script_path(root),
		"duplicate_names": duplicate_names,
		"nodes": nodes,
	}

	var warnings: Array[String] = []
	if not duplicate_names.is_empty():
		warnings.append("Duplicate node names detected: %s" % ", ".join(duplicate_names))

	var write_result := _write_outputs(scene_path, runtime_scene_path, panel_script_path, metadata_path, registry_entry, metadata)
	if not write_result.get("ok", false):
		return write_result

	return {
		"ok": true,
		"ui_id": ui_id,
		"panel_script_path": panel_script_path,
		"metadata_path": metadata_path,
		"registry_path": REGISTRY_PATH,
		"warnings": warnings,
	}


func _write_outputs(source_scene_path: String, runtime_scene_path: String, panel_script_path: String, metadata_path: String, registry_entry: Dictionary, metadata: Dictionary) -> Dictionary:
	var panel_result := _ensure_panel_script(panel_script_path, metadata)
	if not panel_result.get("ok", false):
		return panel_result

	var metadata_result := _write_json(metadata_path, metadata)
	if not metadata_result.get("ok", false):
		return metadata_result

	var runtime_scene_result := _ensure_runtime_scene_copy(source_scene_path, runtime_scene_path, panel_script_path)
	if not runtime_scene_result.get("ok", false):
		return runtime_scene_result

	var registry_result := _update_registry(registry_entry)
	if not registry_result.get("ok", false):
		return registry_result

	return {"ok": true}


func _ensure_runtime_scene_copy(source_scene_path: String, runtime_scene_path: String, panel_script_path: String) -> Dictionary:
	if source_scene_path == runtime_scene_path:
		return {"ok": true}

	if not ResourceLoader.exists(source_scene_path):
		return _failure("Source scene does not exist: %s" % source_scene_path)
	if not ResourceLoader.exists(panel_script_path):
		return _failure("Panel script does not exist yet: %s" % panel_script_path)

	var text_copy_result := _try_write_text_runtime_scene_copy(source_scene_path, runtime_scene_path, panel_script_path)
	if text_copy_result.get("ok", false):
		return text_copy_result

	var packed_scene: PackedScene = load(source_scene_path)
	if packed_scene == null:
		return _failure("Failed to load source scene %s" % source_scene_path)

	var root := packed_scene.instantiate()
	if root == null:
		return _failure("Failed to instantiate source scene %s" % source_scene_path)

	var desired_script: Script = load(panel_script_path)
	if desired_script == null:
		root.queue_free()
		return _failure("Failed to load generated panel script %s" % panel_script_path)

	root.set_script(desired_script)
	var runtime_scene := PackedScene.new()
	var pack_result := runtime_scene.pack(root)
	root.queue_free()
	if pack_result != OK:
		return _failure("Failed to pack runtime scene copy for %s" % source_scene_path)

	var save_result := _save_resource(runtime_scene, runtime_scene_path)
	if not save_result.get("ok", false):
		return save_result

	return {"ok": true}


func _try_write_text_runtime_scene_copy(source_scene_path: String, runtime_scene_path: String, panel_script_path: String) -> Dictionary:
	if not source_scene_path.ends_with(".tscn"):
		return _failure("Text runtime copy only supports .tscn sources.")
	if not FileAccess.file_exists(source_scene_path):
		return _failure("Source scene text does not exist: %s" % source_scene_path)

	var scene_text := FileAccess.get_file_as_string(source_scene_path)
	if scene_text.is_empty():
		return _failure("Source scene text is empty: %s" % source_scene_path)

	scene_text = scene_text.replace('path="%s"' % source_scene_path, 'path="%s"' % runtime_scene_path)
	scene_text = scene_text.replace('path="res://prefab/ui/', 'path="res://prefab/ui_gd/')
	scene_text = _replace_root_script_path(scene_text, panel_script_path)

	return _write_text(runtime_scene_path, scene_text)


func _replace_root_script_path(scene_text: String, panel_script_path: String) -> String:
	var script_index := scene_text.find('type="Script"')
	if script_index == -1:
		return scene_text

	var path_marker := 'path="'
	var path_index := scene_text.find(path_marker, script_index)
	if path_index == -1:
		return scene_text

	var value_start := path_index + path_marker.length()
	var value_end := scene_text.find('"', value_start)
	if value_end == -1:
		return scene_text

	return scene_text.substr(0, value_start) + panel_script_path + scene_text.substr(value_end)


func _ensure_panel_script(panel_script_path: String, metadata: Dictionary) -> Dictionary:
	if FileAccess.file_exists(panel_script_path):
		return {"ok": true}

	var file_name := panel_script_path.get_file().get_basename()
	var script_text := "\n".join([
		"extends \"res://addons/ds_ui/runtime/ui_base.gd\"",
		"",
		"const UI_ID := \"%s\"" % metadata["ui_id"],
		"const UI_METADATA_PATH := \"%s\"" % metadata["metadata_path"],
		"",
		"func get_ui_id() -> String:",
		"\treturn UI_ID",
		"",
		"func get_ui_metadata_path() -> String:",
		"\treturn UI_METADATA_PATH",
		"",
		"func on_create_ui() -> void:",
		"\tpass",
		"",
		"func on_show_ui() -> void:",
		"\tpass",
		"",
		"func on_hide_ui() -> void:",
		"\tpass",
		"",
		"func on_destroy_ui() -> void:",
		"\tpass",
		"",
	])

	var write_result := _write_text(panel_script_path, script_text)
	if not write_result.get("ok", false):
		return write_result

	return {"ok": true, "file_name": file_name}


func _update_registry(registry_entry: Dictionary) -> Dictionary:
	var registry := {
		"version": 1,
		"uis": {},
	}

	if FileAccess.file_exists(REGISTRY_PATH):
		var existing_text := FileAccess.get_file_as_string(REGISTRY_PATH)
		if not existing_text.is_empty():
			var parsed = JSON.parse_string(existing_text)
			if typeof(parsed) == TYPE_DICTIONARY:
				registry = parsed
				if not registry.has("uis") or typeof(registry["uis"]) != TYPE_DICTIONARY:
					registry["uis"] = {}

	registry["uis"][registry_entry["ui_id"]] = registry_entry
	return _write_json(REGISTRY_PATH, registry)


func _collect_node_metadata(root: Node, duplicate_names: Array[String]) -> Array[Dictionary]:
	var results: Array[Dictionary] = []
	var name_counts := _count_names(root)
	var key_counts := {}

	for node in _walk_scene(root):
		var relative_path := "."
		if node != root:
			relative_path = str(root.get_path_to(node))
		var key := _make_unique_key(node.name, key_counts)
		if name_counts.get(node.name, 0) > 1 and not duplicate_names.has(node.name):
			duplicate_names.append(node.name)

		results.append({
			"key": key,
			"name": node.name,
			"path": relative_path,
			"type": node.get_class(),
			"script_path": _get_script_path(node),
			"is_root": node == root,
			"is_nested_ui": node != root and _looks_like_nested_ui(node),
		})

	return results


func _walk_scene(root: Node) -> Array[Node]:
	var nodes: Array[Node] = [root]
	for child in root.get_children():
		if child is Node and child.owner != null:
			nodes.append_array(_walk_scene(child))
	return nodes


func _count_names(root: Node) -> Dictionary:
	var counts := {}
	for node in _walk_scene(root):
		counts[node.name] = counts.get(node.name, 0) + 1
	return counts


func _looks_like_nested_ui(node: Node) -> bool:
	if node.has_meta("ui_id"):
		return true

	var script_path := _get_script_path(node)
	return script_path.ends_with("Panel.cs") or script_path.ends_with("Panel.gd") or script_path.ends_with("_panel.gd")


func _make_unique_key(name: String, key_counts: Dictionary) -> String:
	var base := _to_snake_case(name)
	if base.is_empty():
		base = "node"
	var count := int(key_counts.get(base, 0)) + 1
	key_counts[base] = count
	if count == 1:
		return base
	return "%s_%d" % [base, count]


func _resolve_ui_id(root: Node, scene_path: String) -> String:
	if root.has_meta("ui_id"):
		return str(root.get_meta("ui_id"))
	if scene_path.begins_with(UI_PREFAB_DIR):
		return scene_path.trim_prefix(UI_PREFAB_DIR).trim_suffix(".tscn")
	return root.name


func _resolve_runtime_scene_path(scene_path: String) -> String:
	if scene_path.begins_with(UI_PREFAB_DIR):
		return scene_path.replace(UI_PREFAB_DIR, UI_RUNTIME_SCENE_DIR)
	return scene_path


func _is_migratable_ui(root: Node, scene_path: String) -> bool:
	if root.has_meta("ui_id"):
		return true
	if scene_path.begins_with(UI_PREFAB_DIR):
		return true

	var script_path := _get_script_path(root)
	return script_path.ends_with("Panel.gd") or script_path.ends_with("_panel.gd")


func _extract_layer(root: Node) -> String:
	if root.has_meta("ui_layer"):
		return str(root.get_meta("ui_layer")).to_lower()

	for property_info in root.get_property_list():
		var property_name := str(property_info.get("name", ""))
		if property_name.to_lower() == "layer":
			return _normalize_layer_value(root.get(property_name))
	return "middle"


func _extract_mode(root: Node) -> String:
	if root.has_meta("ui_mode"):
		return str(root.get_meta("ui_mode")).to_lower()
	return "normal"


func _normalize_layer_value(value: Variant) -> String:
	match typeof(value):
		TYPE_INT:
			match int(value):
				0:
					return "bottom"
				1:
					return "middle"
				2:
					return "height"
				3:
					return "pop"
		TYPE_STRING:
			return str(value).to_lower()
	return "middle"


func _get_script_path(node: Node) -> String:
	var script = node.get_script()
	if script == null:
		return ""
	if script is Script:
		return script.resource_path
	return ""


func _to_lower_camel(value: String) -> String:
	if value.is_empty():
		return value
	return value.left(1).to_lower() + value.substr(1)


func _to_snake_case(value: String) -> String:
	var buffer := PackedStringArray()
	var current := ""
	for character in value:
		var unicode := character.unicode_at(0)
		var is_upper := unicode >= 65 and unicode <= 90
		var is_lower := unicode >= 97 and unicode <= 122
		var is_digit := unicode >= 48 and unicode <= 57
		var is_alnum := is_upper or is_lower or is_digit
		if is_alnum:
			if is_upper and not current.is_empty():
				buffer.append(current.to_lower())
				current = character
			else:
				current += character
		elif not current.is_empty():
			buffer.append(current.to_lower())
			current = ""
	if not current.is_empty():
		buffer.append(current.to_lower())
	return "_".join(buffer)


func _write_json(path: String, data: Variant) -> Dictionary:
	return _write_text(path, JSON.stringify(data, "\t"))


func _save_resource(resource: Resource, path: String) -> Dictionary:
	var global_dir := ProjectSettings.globalize_path(path.get_base_dir())
	if DirAccess.make_dir_recursive_absolute(global_dir) != OK:
		return _failure("Failed to create directory for %s" % path)

	var result := ResourceSaver.save(resource, path)
	if result != OK:
		return _failure("Failed to save resource %s" % path)
	return {"ok": true}


func _write_text(path: String, contents: String) -> Dictionary:
	var global_dir := ProjectSettings.globalize_path(path.get_base_dir())
	if DirAccess.make_dir_recursive_absolute(global_dir) != OK:
		return _failure("Failed to create directory for %s" % path)

	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return _failure("Failed to open %s for writing." % path)
	file.store_string(contents)
	file.close()
	return {"ok": true}


func _failure(message: String) -> Dictionary:
	return {
		"ok": false,
		"message": message,
	}
