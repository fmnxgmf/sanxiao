@tool
extends Node

signal changed(latest_text: String)

const MAX_LOG_LENGTH := 10000
const TRIMMED_LENGTH := 9500

var _all_log_message := ""


func get_all_log_message() -> String:
	return _all_log_message


func log_message(message: Variant) -> void:
	_append("[log]" + _stringify(message))


func log_error(message: Variant) -> void:
	_append("[error]" + _stringify(message))


func clear() -> void:
	_all_log_message = ""
	changed.emit(_all_log_message)


func _append(message: String) -> void:
	_all_log_message = message + "\n" + _all_log_message
	if _all_log_message.length() > MAX_LOG_LENGTH:
		_all_log_message = _all_log_message.substr(0, TRIMMED_LENGTH)
	changed.emit(_all_log_message)


func _stringify(value: Variant) -> String:
	if value == null:
		return "null"
	return str(value)
