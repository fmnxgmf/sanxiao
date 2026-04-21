@tool
extends Node

signal changed

var show_fps := false
var fps_limit := 60
var debug_draw := false
var max_hp := 100
var hp := 100
var max_shield := 100
var shield := 100
var camera_zoom := 1.0


func set_show_fps(value: bool) -> void:
	if show_fps == value:
		return
	show_fps = value
	changed.emit()


func set_fps_limit(value: int) -> void:
	if fps_limit == value:
		return
	fps_limit = value
	changed.emit()


func set_debug_draw(value: bool) -> void:
	if debug_draw == value:
		return
	debug_draw = value
	changed.emit()


func set_max_hp(value: int) -> void:
	if max_hp == value:
		return
	max_hp = value
	changed.emit()


func set_hp(value: int) -> void:
	if hp == value:
		return
	hp = value
	changed.emit()


func set_max_shield(value: int) -> void:
	if max_shield == value:
		return
	max_shield = value
	changed.emit()


func set_shield(value: int) -> void:
	if shield == value:
		return
	shield = value
	changed.emit()


func multiply_camera_zoom(multiplier: float) -> void:
	camera_zoom *= multiplier
	changed.emit()


func reset_camera_zoom() -> void:
	if is_equal_approx(camera_zoom, 1.0):
		return
	camera_zoom = 1.0
	changed.emit()
