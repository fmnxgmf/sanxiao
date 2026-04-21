class_name MatchHUD
extends Control

signal start_requested
signal restart_requested

const READY_TITLE := "准备中"
const RUNNING_TITLE := "对局中"
const SUCCESS_TITLE := "挑战成功"
const FAILURE_TITLE := "本局结束"
const DEFAULT_SUCCESS_MESSAGE := "已达成目标。"
const DEFAULT_FAILURE_MESSAGE := "步数已用尽。"

@onready var score_value: Label = %ScoreValue
@onready var moves_value: Label = %MovesValue
@onready var target_value: Label = %TargetValue
@onready var state_title: Label = %StateTitle
@onready var status_label: Label = %StatusLabel
@onready var result_label: Label = %ResultLabel
@onready var start_button: Button = %StartButton
@onready var restart_button: Button = %RestartButton


func _ready() -> void:
	start_button.pressed.connect(_on_start_pressed)
	restart_button.pressed.connect(_on_restart_pressed)
	show_idle()


func set_score(value: int) -> void:
	score_value.text = str(value)


func set_moves(value: int) -> void:
	moves_value.text = str(value)


func set_target(value: String) -> void:
	target_value.text = value


func set_status(message: String) -> void:
	status_label.text = message


func show_idle() -> void:
	state_title.text = READY_TITLE
	result_label.visible = false
	result_label.text = ""
	start_button.visible = true
	start_button.disabled = false
	restart_button.visible = false
	restart_button.disabled = false


func show_running() -> void:
	state_title.text = RUNNING_TITLE
	result_label.visible = false
	result_label.text = ""
	start_button.visible = false
	start_button.disabled = false
	restart_button.visible = true
	restart_button.disabled = false


func show_result(success: bool, message: String = "") -> void:
	state_title.text = SUCCESS_TITLE if success else FAILURE_TITLE
	result_label.visible = true
	result_label.text = message if message != "" else (DEFAULT_SUCCESS_MESSAGE if success else DEFAULT_FAILURE_MESSAGE)
	start_button.visible = false
	start_button.disabled = false
	restart_button.visible = true
	restart_button.disabled = false


func _on_start_pressed() -> void:
	start_requested.emit()


func _on_restart_pressed() -> void:
	restart_requested.emit()
