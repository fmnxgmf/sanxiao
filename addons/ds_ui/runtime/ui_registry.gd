@tool
extends RefCounted

const REGISTRY_PATH := "res://addons/ds_ui/generated/ui_registry.json"

var _registry: Dictionary = {"version": 1, "uis": {}}
var _metadata_cache: Dictionary = {}


func reload() -> Dictionary:
	_registry = {"version": 1, "uis": {}}
	_metadata_cache.clear()

	if not FileAccess.file_exists(REGISTRY_PATH):
		return _registry

	var text := FileAccess.get_file_as_string(REGISTRY_PATH)
	if text.is_empty():
		return _registry

	var parsed = JSON.parse_string(text)
	if typeof(parsed) == TYPE_DICTIONARY:
		_registry = parsed
		if not _registry.has("uis") or typeof(_registry["uis"]) != TYPE_DICTIONARY:
			_registry["uis"] = {}
	return _registry


func has_ui(ui_id: String) -> bool:
	return _registry.get("uis", {}).has(ui_id)


func get_entry(ui_id: String) -> Dictionary:
	return _registry.get("uis", {}).get(ui_id, {})


func get_metadata(ui_id: String) -> Dictionary:
	if _metadata_cache.has(ui_id):
		return _metadata_cache[ui_id]

	var entry := get_entry(ui_id)
	if entry.is_empty():
		return {}

	var metadata_path := str(entry.get("metadata_path", ""))
	if metadata_path.is_empty() or not FileAccess.file_exists(metadata_path):
		return {}

	var text := FileAccess.get_file_as_string(metadata_path)
	if text.is_empty():
		return {}

	var parsed = JSON.parse_string(text)
	if typeof(parsed) == TYPE_DICTIONARY:
		_metadata_cache[ui_id] = parsed
		return parsed

	return {}
