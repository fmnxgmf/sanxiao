class_name MatchHUD
extends Control

signal start_requested
signal restart_requested
signal next_level_requested
signal pause_requested
signal resume_requested
signal booster_shuffle_requested
signal booster_swap_requested
signal booster_hammer_requested
signal booster_bomb_requested
signal booster_wand_requested

const READY_TITLE := "开心消消乐"
const RUNNING_TITLE := "3关"
const PAUSE_TITLE := "暂停"
const SUCCESS_TITLE := "挑战成功"
const FAILURE_TITLE := "本局结束"
const DEFAULT_SUCCESS_MESSAGE := "已完成本关目标。"
const DEFAULT_FAILURE_MESSAGE := "步数已用尽。"
const TARGET_CARD_SIZE := Vector2(86.0, 64.0)
const TOOL_CARD_SIZE := Vector2(82.0, 92.0)
const TOOL_CARD_SIZE_COMPACT := Vector2(70.0, 80.0)
const TOOL_ICON_SIZE := Vector2(56.0, 56.0)
const TOOL_ICON_SIZE_COMPACT := Vector2(48.0, 48.0)

var score_value: Label
var moves_value: Label
var target_value: Label
var state_title: Label
var status_label: Label
var result_label: Label
var stars_label: Label
var start_button: Button
var restart_button: Button
var next_level_button: Button
var resume_button: Button
var pause_button: Button
var shuffle_button: Button
var swap_button: Button
var bomb_button: Button
var hammer_button: Button
var wand_button: Button
var shuffle_badge_label: Label
var swap_badge_label: Label
var bomb_badge_label: Label
var hammer_badge_label: Label
var wand_badge_label: Label
var modal_panel: PanelContainer
var modal_dim: ColorRect
var top_bar: HBoxContainer
var booster_dock: PanelContainer
var booster_bar: HBoxContainer
var level_card: PanelContainer
var moves_card: PanelContainer
var score_panel: PanelContainer
var goal_count_labels: Array[Label] = []
var goal_cards: Array[PanelContainer] = []
var tool_buttons: Array[Button] = []
var booster_card_wrappers: Array[PanelContainer] = []
var compact_mode: bool = false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_layout()
	start_button.pressed.connect(_on_start_pressed)
	restart_button.pressed.connect(_on_restart_pressed)
	next_level_button.pressed.connect(_on_next_level_pressed)
	resume_button.pressed.connect(_on_resume_pressed)
	pause_button.pressed.connect(_on_pause_pressed)
	shuffle_button.pressed.connect(_on_shuffle_pressed)
	swap_button.pressed.connect(_on_swap_pressed)
	bomb_button.pressed.connect(_on_bomb_pressed)
	hammer_button.pressed.connect(_on_hammer_pressed)
	wand_button.pressed.connect(_on_wand_pressed)
	show_idle()


func set_level(value: int) -> void:
	state_title.text = "%d关" % value


func set_score(value: int) -> void:
	score_value.text = str(value)


func set_moves(value: int) -> void:
	moves_value.text = str(value)


func set_target(value: String) -> void:
	target_value.text = value


func set_goal_counts(counts: Array[int]) -> void:
	for index in range(goal_count_labels.size()):
		var amount := 0
		if index < counts.size():
			amount = counts[index]
		goal_count_labels[index].text = str(amount)


func set_shuffle_count(value: int) -> void:
	_set_booster_count(shuffle_button, shuffle_badge_label, value)


func set_swap_count(value: int) -> void:
	_set_booster_count(swap_button, swap_badge_label, value)


func set_hammer_count(value: int) -> void:
	_set_booster_count(hammer_button, hammer_badge_label, value)


func set_bomb_count(value: int) -> void:
	_set_booster_count(bomb_button, bomb_badge_label, value)


func set_wand_count(value: int) -> void:
	_set_booster_count(wand_button, wand_badge_label, value)


func set_status(message: String) -> void:
	status_label.text = message


func show_idle() -> void:
	_set_modal(true)
	state_title.text = READY_TITLE
	stars_label.visible = false
	stars_label.text = ""
	result_label.visible = true
	result_label.text = "收集目标动物，清除藤蔓和木箱，在步数耗尽前完成挑战。"
	start_button.visible = true
	resume_button.visible = false
	next_level_button.visible = false
	restart_button.visible = false
	target_value.visible = true


func show_running() -> void:
	_set_modal(false)
	state_title.text = RUNNING_TITLE
	stars_label.visible = false
	stars_label.text = ""
	result_label.visible = false
	result_label.text = ""
	start_button.visible = false
	resume_button.visible = false
	next_level_button.visible = false
	restart_button.visible = true
	target_value.visible = true


func show_pause() -> void:
	_set_modal(true)
	state_title.text = PAUSE_TITLE
	stars_label.visible = false
	stars_label.text = ""
	result_label.visible = true
	result_label.text = "休息一下，回来继续闯关。"
	start_button.visible = false
	resume_button.visible = true
	next_level_button.visible = false
	restart_button.visible = true


func show_result(success: bool, message: String = "", stars: int = 0, has_next_level: bool = false) -> void:
	_set_modal(true)
	state_title.text = SUCCESS_TITLE if success else FAILURE_TITLE
	stars_label.visible = true
	stars_label.text = _format_stars(stars if success else 0)
	result_label.visible = true
	result_label.text = message if message != "" else (DEFAULT_SUCCESS_MESSAGE if success else DEFAULT_FAILURE_MESSAGE)
	start_button.visible = false
	resume_button.visible = false
	next_level_button.visible = success and has_next_level
	restart_button.visible = true


func is_modal_open() -> bool:
	return modal_panel != null and modal_panel.visible


func set_compact_mode(enabled: bool) -> void:
	compact_mode = enabled
	if top_bar == null:
		return
	if enabled:
		top_bar.offset_left = 8.0
		top_bar.offset_top = 8.0
		top_bar.offset_right = -8.0
		top_bar.offset_bottom = 78.0
		top_bar.add_theme_constant_override("separation", 6)
		level_card.custom_minimum_size = Vector2(70.0, 62.0)
		moves_card.custom_minimum_size = Vector2(82.0, 66.0)
		score_panel.visible = false
		if booster_dock != null:
			booster_dock.offset_left = 10.0
			booster_dock.offset_top = -96.0
			booster_dock.offset_right = -10.0
			booster_dock.offset_bottom = -6.0
		booster_bar.add_theme_constant_override("separation", 5)
		for card in goal_cards:
			card.custom_minimum_size = Vector2(72.0, 56.0)
		for button in tool_buttons:
			button.custom_minimum_size = TOOL_ICON_SIZE_COMPACT
		for wrap in booster_card_wrappers:
			wrap.custom_minimum_size = TOOL_CARD_SIZE_COMPACT
		for button in tool_buttons:
			_apply_booster_button_theme(button)
	else:
		top_bar.offset_left = 10.0
		top_bar.offset_top = 12.0
		top_bar.offset_right = -10.0
		top_bar.offset_bottom = 94.0
		top_bar.add_theme_constant_override("separation", 8)
		level_card.custom_minimum_size = Vector2(82.0, 72.0)
		moves_card.custom_minimum_size = Vector2(94.0, 78.0)
		score_panel.visible = true
		if booster_dock != null:
			booster_dock.offset_left = 14.0
			booster_dock.offset_top = -118.0
			booster_dock.offset_right = -14.0
			booster_dock.offset_bottom = -8.0
		booster_bar.add_theme_constant_override("separation", 10)
		for card in goal_cards:
			card.custom_minimum_size = TARGET_CARD_SIZE
		for button in tool_buttons:
			button.custom_minimum_size = TOOL_ICON_SIZE
		for wrap in booster_card_wrappers:
			wrap.custom_minimum_size = TOOL_CARD_SIZE
		for button in tool_buttons:
			_apply_booster_button_theme(button)


func _build_layout() -> void:
	_add_top_bar()
	_add_bottom_tools()
	_add_modal()


func _add_top_bar() -> void:
	top_bar = HBoxContainer.new()
	top_bar.name = "TopBar"
	top_bar.anchor_left = 0.0
	top_bar.anchor_top = 0.0
	top_bar.anchor_right = 1.0
	top_bar.anchor_bottom = 0.0
	top_bar.offset_left = 10.0
	top_bar.offset_top = 12.0
	top_bar.offset_right = -10.0
	top_bar.offset_bottom = 94.0
	top_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	top_bar.add_theme_constant_override("separation", 8)
	top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(top_bar)

	level_card = _make_panel("LevelCard", Color(0.20, 0.62, 0.42, 0.92), Color(0.79, 1.0, 0.71, 0.45), 28)
	level_card.custom_minimum_size = Vector2(82.0, 72.0)
	top_bar.add_child(level_card)
	var level_box := VBoxContainer.new()
	level_box.alignment = BoxContainer.ALIGNMENT_CENTER
	level_box.add_theme_constant_override("separation", 6)
	level_card.add_child(level_box)
	state_title = _make_label("3关", 24, HORIZONTAL_ALIGNMENT_CENTER, Color.WHITE)
	level_box.add_child(state_title)
	pause_button = Button.new()
	pause_button.text = "×"
	pause_button.focus_mode = Control.FOCUS_NONE
	pause_button.custom_minimum_size = Vector2(44.0, 34.0)
	level_box.add_child(pause_button)

	var goals := HBoxContainer.new()
	goals.name = "GoalCards"
	goals.alignment = BoxContainer.ALIGNMENT_CENTER
	goals.add_theme_constant_override("separation", 8)
	top_bar.add_child(goals)
	goals.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_add_goal_card(goals, "res://png/generated/items_ai/item_chick.png", 8)
	_add_goal_card(goals, "res://png/generated/items_ai/item_bear.png", 8)
	_add_goal_card(goals, "res://png/generated/obstacles_ai/obstacle_crate.png", 4)

	moves_card = _make_panel("MovesCard", Color(0.55, 0.23, 0.11, 0.96), Color(1.0, 0.58, 0.25, 0.75), 28)
	moves_card.custom_minimum_size = Vector2(94.0, 78.0)
	top_bar.add_child(moves_card)
	var moves_box := VBoxContainer.new()
	moves_box.alignment = BoxContainer.ALIGNMENT_CENTER
	moves_card.add_child(moves_box)
	moves_box.add_child(_make_label("剩余步数", 15, HORIZONTAL_ALIGNMENT_CENTER, Color(1.0, 0.87, 0.58, 1.0)))
	moves_value = _make_label("22", 34, HORIZONTAL_ALIGNMENT_CENTER, Color(1.0, 0.88, 0.31, 1.0))
	moves_box.add_child(moves_value)

	score_panel = _make_panel("ScoreBadge", Color(0.19, 0.60, 0.42, 0.78), Color(1.0, 1.0, 1.0, 0.2), 20)
	score_panel.anchor_left = 0.0
	score_panel.anchor_top = 0.0
	score_panel.anchor_right = 0.0
	score_panel.anchor_bottom = 0.0
	score_panel.offset_left = 12.0
	score_panel.offset_top = 104.0
	score_panel.offset_right = 86.0
	score_panel.offset_bottom = 164.0
	add_child(score_panel)
	var score_box := VBoxContainer.new()
	score_box.alignment = BoxContainer.ALIGNMENT_CENTER
	score_panel.add_child(score_box)
	score_box.add_child(_make_label("分数", 16, HORIZONTAL_ALIGNMENT_CENTER, Color.WHITE))
	score_value = _make_label("0", 20, HORIZONTAL_ALIGNMENT_CENTER, Color.WHITE)
	score_box.add_child(score_value)


func _add_goal_card(parent: Control, texture_path: String, amount: int) -> void:
	var card := _make_panel("GoalCard", Color(0.93, 0.63, 0.38, 0.95), Color(0.54, 0.25, 0.15, 0.55), 20)
	card.custom_minimum_size = TARGET_CARD_SIZE
	parent.add_child(card)
	goal_cards.append(card)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 4)
	card.add_child(row)
	var icon := TextureRect.new()
	icon.custom_minimum_size = Vector2(40.0, 40.0)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture = _load_texture(texture_path)
	row.add_child(icon)
	var count_label := _make_label(str(amount), 22, HORIZONTAL_ALIGNMENT_CENTER, Color.WHITE)
	count_label.add_theme_color_override("font_shadow_color", Color(0.36, 0.16, 0.09, 0.85))
	count_label.add_theme_constant_override("shadow_offset_x", 2)
	count_label.add_theme_constant_override("shadow_offset_y", 2)
	row.add_child(count_label)
	goal_count_labels.append(count_label)


func _add_bottom_tools() -> void:
	booster_dock = PanelContainer.new()
	booster_dock.name = "BoosterDock"
	booster_dock.anchor_left = 0.0
	booster_dock.anchor_top = 1.0
	booster_dock.anchor_right = 1.0
	booster_dock.anchor_bottom = 1.0
	booster_dock.offset_left = 14.0
	booster_dock.offset_top = -118.0
	booster_dock.offset_right = -14.0
	booster_dock.offset_bottom = -8.0
	booster_dock.mouse_filter = Control.MOUSE_FILTER_STOP
	var dock_style := _make_booster_dock_stylebox()
	booster_dock.add_theme_stylebox_override("panel", dock_style)
	add_child(booster_dock)

	var dock_inner := MarginContainer.new()
	dock_inner.add_theme_constant_override("margin_left", 4)
	dock_inner.add_theme_constant_override("margin_top", 2)
	dock_inner.add_theme_constant_override("margin_right", 4)
	dock_inner.add_theme_constant_override("margin_bottom", 4)
	booster_dock.add_child(dock_inner)

	booster_bar = HBoxContainer.new()
	booster_bar.name = "BoosterBar"
	booster_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	booster_bar.add_theme_constant_override("separation", 10)
	booster_bar.mouse_filter = Control.MOUSE_FILTER_STOP
	dock_inner.add_child(booster_bar)

	shuffle_button = _add_tool_button(booster_bar, "洗牌", "3", "res://png/generated/boosters_ai/booster_shuffle.png")
	shuffle_badge_label = _get_last_tool_badge()
	swap_button = _add_tool_button(booster_bar, "交换", "1", "res://png/generated/boosters_ai/booster_swap.png")
	swap_badge_label = _get_last_tool_badge()
	bomb_button = _add_tool_button(booster_bar, "爆破", "1", "res://png/generated/boosters_ai/booster_rainbow_bomb.png")
	bomb_badge_label = _get_last_tool_badge()
	hammer_button = _add_tool_button(booster_bar, "锤子", "2", "res://png/generated/boosters_ai/booster_hammer.png")
	hammer_badge_label = _get_last_tool_badge()
	wand_button = _add_tool_button(booster_bar, "星星", "1", "res://png/generated/boosters_ai/booster_magic_wand.png")
	wand_badge_label = _get_last_tool_badge()


func _make_booster_dock_stylebox() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.14, 0.20, 0.62)
	style.border_color = Color(0.45, 0.82, 0.95, 0.42)
	style.set_border_width_all(2)
	style.corner_radius_top_left = 22
	style.corner_radius_top_right = 22
	style.corner_radius_bottom_right = 22
	style.corner_radius_bottom_left = 22
	style.content_margin_left = 12.0
	style.content_margin_top = 10.0
	style.content_margin_right = 12.0
	style.content_margin_bottom = 10.0
	style.shadow_color = Color(0.0, 0.0, 0.0, 0.38)
	style.shadow_size = 14
	style.shadow_offset = Vector2(0.0, -5.0)
	return style


func _make_booster_card_stylebox() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.96, 0.99, 1.0, 0.38)
	style.border_color = Color(1.0, 0.82, 0.45, 0.55)
	style.set_border_width_all(2)
	style.corner_radius_top_left = 18
	style.corner_radius_top_right = 18
	style.corner_radius_bottom_right = 18
	style.corner_radius_bottom_left = 18
	style.content_margin_left = 8.0
	style.content_margin_top = 8.0
	style.content_margin_right = 8.0
	style.content_margin_bottom = 6.0
	return style


func _make_badge_pill_stylebox() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.94, 0.38, 0.24, 1.0)
	style.border_color = Color(1.0, 0.62, 0.38, 0.75)
	style.set_border_width_all(1)
	style.corner_radius_top_left = 12
	style.corner_radius_top_right = 12
	style.corner_radius_bottom_right = 12
	style.corner_radius_bottom_left = 12
	style.content_margin_left = 10.0
	style.content_margin_top = 3.0
	style.content_margin_right = 10.0
	style.content_margin_bottom = 3.0
	return style


func _make_circle_icon_style(fill: Color, corner_radius: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.set_corner_radius_all(corner_radius)
	return style


func _apply_booster_button_theme(button: Button) -> void:
	var r := int(mini(button.custom_minimum_size.x, button.custom_minimum_size.y) * 0.5)
	r = maxi(r, 20)
	button.add_theme_stylebox_override("normal", _make_circle_icon_style(Color(1.0, 1.0, 1.0, 0.18), r))
	button.add_theme_stylebox_override("hover", _make_circle_icon_style(Color(1.0, 1.0, 1.0, 0.32), r))
	button.add_theme_stylebox_override("pressed", _make_circle_icon_style(Color(0.85, 0.93, 1.0, 0.42), r))
	button.add_theme_stylebox_override("disabled", _make_circle_icon_style(Color(0.45, 0.52, 0.58, 0.35), r))
	button.add_theme_color_override("icon_disabled_modulate", Color(0.72, 0.76, 0.8, 0.85))


func _add_tool_button(parent: Control, title: String, badge: String, icon_path: String = "") -> Button:
	var wrapper := PanelContainer.new()
	wrapper.name = "%sTool" % title
	wrapper.mouse_filter = Control.MOUSE_FILTER_STOP
	wrapper.custom_minimum_size = TOOL_CARD_SIZE
	wrapper.add_theme_stylebox_override("panel", _make_booster_card_stylebox())
	parent.add_child(wrapper)
	booster_card_wrappers.append(wrapper)

	var stack := VBoxContainer.new()
	stack.alignment = BoxContainer.ALIGNMENT_CENTER
	stack.add_theme_constant_override("separation", 6)
	wrapper.add_child(stack)

	var button := Button.new()
	button.text = title
	button.focus_mode = Control.FOCUS_NONE
	button.flat = true
	button.custom_minimum_size = TOOL_ICON_SIZE
	var icon_tex := _load_texture(icon_path)
	if icon_tex != null:
		button.icon = icon_tex
		button.expand_icon = true
		button.text = ""
	_apply_booster_button_theme(button)
	stack.add_child(button)

	var badge_panel := PanelContainer.new()
	badge_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge_panel.add_theme_stylebox_override("panel", _make_badge_pill_stylebox())
	stack.add_child(badge_panel)

	var badge_label := _make_label(badge, 15, HORIZONTAL_ALIGNMENT_CENTER, Color(1.0, 0.97, 0.94, 1.0))
	badge_label.add_theme_color_override("font_shadow_color", Color(0.35, 0.1, 0.06, 0.65))
	badge_label.add_theme_constant_override("shadow_offset_x", 1)
	badge_label.add_theme_constant_override("shadow_offset_y", 1)
	badge_panel.add_child(badge_label)

	tool_buttons.append(button)
	return button


func _get_last_tool_badge() -> Label:
	if booster_bar == null or booster_bar.get_child_count() <= 0:
		return null
	var wrapper := booster_bar.get_child(booster_bar.get_child_count() - 1) as Control
	if wrapper == null or wrapper.get_child_count() <= 0:
		return null
	var stack := wrapper.get_child(0) as VBoxContainer
	if stack == null or stack.get_child_count() < 2:
		return null
	var badge_panel := stack.get_child(1) as PanelContainer
	if badge_panel == null or badge_panel.get_child_count() < 1:
		return null
	return badge_panel.get_child(0) as Label


func _set_booster_count(button: Button, badge_label: Label, value: int) -> void:
	if badge_label != null:
		badge_label.text = str(value)
		badge_label.modulate = Color(1.0, 1.0, 1.0, 1.0) if value > 0 else Color(0.9, 0.9, 0.92, 0.82)
		var pill := badge_label.get_parent() as PanelContainer
		if pill != null:
			pill.modulate = Color(0.78, 0.8, 0.84, 0.78) if value <= 0 else Color.WHITE
		var stack := badge_label.get_parent().get_parent() as VBoxContainer
		if stack != null:
			var wrap := stack.get_parent() as PanelContainer
			if wrap != null:
				wrap.modulate = Color(0.78, 0.82, 0.86, 0.88) if value <= 0 else Color.WHITE
	if button != null:
		button.disabled = value <= 0


func _format_stars(stars: int) -> String:
	var clamped := clampi(stars, 0, 3)
	var text := ""
	for index in range(3):
		text += "★" if index < clamped else "☆"
	return text


func _load_texture(resource_path: String) -> Texture2D:
	if ResourceLoader.exists(resource_path):
		var texture := load(resource_path) as Texture2D
		if texture != null:
			return texture
	var image := Image.new()
	if image.load(resource_path) != OK:
		return null
	return ImageTexture.create_from_image(image)


func _add_modal() -> void:
	modal_dim = ColorRect.new()
	modal_dim.name = "ModalDim"
	modal_dim.anchor_right = 1.0
	modal_dim.anchor_bottom = 1.0
	modal_dim.color = Color(0.02, 0.04, 0.08, 0.36)
	modal_dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(modal_dim)

	var center := CenterContainer.new()
	center.name = "ModalCenter"
	center.anchor_right = 1.0
	center.anchor_bottom = 1.0
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	modal_dim.add_child(center)

	modal_panel = _make_panel("ModalPanel", Color(0.10, 0.25, 0.32, 0.96), Color(0.97, 0.72, 0.35, 0.78), 30)
	modal_panel.custom_minimum_size = Vector2(360.0, 290.0)
	center.add_child(modal_panel)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 30)
	margin.add_theme_constant_override("margin_top", 26)
	margin.add_theme_constant_override("margin_right", 30)
	margin.add_theme_constant_override("margin_bottom", 26)
	modal_panel.add_child(margin)
	var body := VBoxContainer.new()
	body.alignment = BoxContainer.ALIGNMENT_CENTER
	body.add_theme_constant_override("separation", 16)
	margin.add_child(body)
	target_value = _make_label("目标：消除指定动物", 22, HORIZONTAL_ALIGNMENT_CENTER, Color(0.98, 0.96, 0.78, 1.0))
	target_value.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(target_value)
	status_label = _make_label("点击开始游戏。", 24, HORIZONTAL_ALIGNMENT_CENTER, Color.WHITE)
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(status_label)
	stars_label = _make_label("", 34, HORIZONTAL_ALIGNMENT_CENTER, Color(1.0, 0.90, 0.22, 1.0))
	stars_label.visible = false
	stars_label.add_theme_color_override("font_shadow_color", Color(0.42, 0.19, 0.04, 0.85))
	stars_label.add_theme_constant_override("shadow_offset_x", 2)
	stars_label.add_theme_constant_override("shadow_offset_y", 3)
	body.add_child(stars_label)
	result_label = _make_label("", 24, HORIZONTAL_ALIGNMENT_CENTER, Color(1.0, 0.86, 0.48, 1.0))
	result_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(result_label)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 14)
	body.add_child(buttons)
	start_button = _make_modal_button("开始")
	buttons.add_child(start_button)
	resume_button = _make_modal_button("继续")
	buttons.add_child(resume_button)
	next_level_button = _make_modal_button("下一关")
	buttons.add_child(next_level_button)
	restart_button = _make_modal_button("重开")
	buttons.add_child(restart_button)


func _make_modal_button(text_value: String) -> Button:
	var button := Button.new()
	button.text = text_value
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(118.0, 58.0)
	return button


func _make_panel(node_name: String, bg_color: Color, border_color: Color, radius: int) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.name = node_name
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var style := StyleBoxFlat.new()
	style.bg_color = bg_color
	style.border_color = border_color
	style.border_width_left = 3
	style.border_width_top = 3
	style.border_width_right = 3
	style.border_width_bottom = 3
	style.corner_radius_top_left = radius
	style.corner_radius_top_right = radius
	style.corner_radius_bottom_right = radius
	style.corner_radius_bottom_left = radius
	style.content_margin_left = 10.0
	style.content_margin_top = 8.0
	style.content_margin_right = 10.0
	style.content_margin_bottom = 8.0
	panel.add_theme_stylebox_override("panel", style)
	return panel


func _make_label(text_value: String, font_size: int, alignment: HorizontalAlignment, color: Color) -> Label:
	var label := Label.new()
	label.text = text_value
	label.horizontal_alignment = alignment
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label


func _set_modal(open: bool) -> void:
	if modal_dim != null:
		modal_dim.visible = open
	if modal_panel != null:
		modal_panel.visible = open


func _on_start_pressed() -> void:
	start_requested.emit()


func _on_restart_pressed() -> void:
	restart_requested.emit()


func _on_next_level_pressed() -> void:
	next_level_requested.emit()


func _on_pause_pressed() -> void:
	pause_requested.emit()


func _on_resume_pressed() -> void:
	resume_requested.emit()


func _on_shuffle_pressed() -> void:
	booster_shuffle_requested.emit()


func _on_swap_pressed() -> void:
	booster_swap_requested.emit()


func _on_bomb_pressed() -> void:
	booster_bomb_requested.emit()


func _on_hammer_pressed() -> void:
	booster_hammer_requested.emit()


func _on_wand_pressed() -> void:
	booster_wand_requested.emit()
