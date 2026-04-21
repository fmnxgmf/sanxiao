extends Node2D

signal board_initialized(snapshot: Array)
signal turn_resolved(summary: Dictionary)
signal extension_point_requested(hook: StringName, payload: Dictionary)

const BOARD_COLUMNS := 8
const BOARD_ROWS := 8
const CELL_SIZE := 78.0
const BOARD_PADDING := 18.0
const BOARD_BG_COLOR := Color(0.11, 0.16, 0.24, 0.96)
const BOARD_GRID_COLOR := Color(0.27, 0.36, 0.51, 1.0)
const SELECT_COLOR := Color(0.98, 0.97, 0.75, 1.0)
const PIECE_TEXTURE_DIR := "res://png/items"
const EXPLOSION_TEXTURE_ROOT := "res://png"
const EXPLOSION_FOLDER_PREFIX := "explosion_item_"
const EXPLOSION_ANIMATION_FPS := 20.0
const EXPLOSION_CHAIN_DELAY := 0.06
const DRAG_TRIGGER_DISTANCE := 18.0
const SWAP_MOVE_DURATION := 0.18
const REFILL_MOVE_DURATION := 0.28
const PIECE_COLORS := [
	Color(0.97, 0.42, 0.40, 1.0),
	Color(0.98, 0.78, 0.34, 1.0),
	Color(0.35, 0.80, 0.53, 1.0),
	Color(0.34, 0.67, 0.97, 1.0),
	Color(0.68, 0.49, 0.93, 1.0)
]
const STARTING_MOVES := 20
const TARGET_SCORE := 1500
const BOARD_OFFSET := Vector2(0.0, 40.0)

@onready var world_camera: Camera2D = %WorldCamera
@onready var board_root: Node2D = %BoardRoot
@onready var effects_root: Node2D = %EffectsRoot
@onready var hud: MatchHUD = $HudLayer/HudRoot/HUD

var board_rect: Rect2 = Rect2(Vector2.ZERO, Vector2.ZERO)
var board: Match3Board = null
var score: int = 0
var moves_remaining: int = STARTING_MOVES
var is_round_running: bool = false
var selected_cell: Vector2i = Vector2i(-1, -1)
var validation_ran: bool = false
var piece_textures: Array[Texture2D] = []
var explosion_frames_by_piece: Dictionary = {}
var pointer_is_down: bool = false
var pointer_down_position: Vector2 = Vector2.ZERO
var pointer_down_cell: Vector2i = Vector2i(-1, -1)
var swap_anim_busy: bool = false


func _ready() -> void:
	_load_piece_textures()
	_load_explosion_frames()
	get_viewport().size_changed.connect(_sync_layout)
	hud.start_requested.connect(_on_start_requested)
	hud.restart_requested.connect(_on_restart_requested)
	_sync_layout()
	_prepare_idle_state()
	if DisplayServer.get_name() == "headless" and not validation_ran:
		validation_ran = true
		call_deferred("_run_headless_validation")
	print("Main scene flow ready")


func _draw() -> void:
	if board_rect.size == Vector2.ZERO:
		return

	draw_rect(board_rect, BOARD_BG_COLOR, true)
	draw_rect(board_rect, BOARD_GRID_COLOR, false, 3.0)

	for row in range(BOARD_ROWS):
		for column in range(BOARD_COLUMNS):
			var cell_rect: Rect2 = _get_cell_rect(Vector2i(column, row))
			draw_rect(cell_rect, BOARD_GRID_COLOR, false, 1.0)
			if board == null:
				continue
			var piece_id: int = board.get_cell(column, row)
			if piece_id == Match3Board.EMPTY:
				continue
			if not piece_textures.is_empty():
				var texture: Texture2D = piece_textures[posmod(piece_id, piece_textures.size())]
				var inset: float = maxf(CELL_SIZE * 0.1, 4.0)
				draw_texture_rect(texture, cell_rect.grow(-inset), false)
			else:
				var color_index: int = posmod(piece_id, PIECE_COLORS.size())
				draw_circle(cell_rect.get_center(), CELL_SIZE * 0.31, PIECE_COLORS[color_index])

	if _has_selected_cell():
		draw_rect(_get_cell_rect(selected_cell).grow(-4.0), SELECT_COLOR, false, 4.0)


func _unhandled_input(event: InputEvent) -> void:
	if swap_anim_busy:
		return
	if event.is_action_pressed("camera_reset"):
		_sync_layout()
		return
	if event.is_action_pressed("camera_zoom_in"):
		world_camera.zoom *= Vector2(0.9, 0.9)
		return
	if event.is_action_pressed("camera_zoom_out"):
		world_camera.zoom *= Vector2(1.1, 1.1)
		return
	if event is InputEventMouseButton:
		var mouse_button := event as InputEventMouseButton
		if mouse_button.button_index != MOUSE_BUTTON_LEFT:
			return
		if mouse_button.pressed:
			_on_pointer_down(mouse_button.position)
		else:
			_on_pointer_up(mouse_button.position)
		return
	if event is InputEventMouseMotion:
		_on_pointer_motion((event as InputEventMouseMotion).position)


func _sync_layout() -> void:
	var board_pixel_size: Vector2 = Vector2(
		float(BOARD_COLUMNS) * CELL_SIZE + BOARD_PADDING * 2.0,
		float(BOARD_ROWS) * CELL_SIZE + BOARD_PADDING * 2.0
	)
	var viewport_size: Vector2 = get_viewport_rect().size
	board_rect = Rect2((viewport_size - board_pixel_size) * 0.5 + BOARD_OFFSET, board_pixel_size)
	board_root.position = board_rect.get_center()
	effects_root.position = board_rect.position
	world_camera.position = viewport_size * 0.5
	world_camera.zoom = Vector2.ONE
	queue_redraw()


func _on_start_requested() -> void:
	if is_round_running:
		hud.set_status("本局进行中，请继续交换方块，或在结束后点击重新开始。")
		return
	_start_round()


func _on_restart_requested() -> void:
	_start_round()


func _prepare_idle_state() -> void:
	board = null
	score = 0
	moves_remaining = STARTING_MOVES
	is_round_running = false
	selected_cell = Vector2i(-1, -1)
	pointer_is_down = false
	pointer_down_cell = Vector2i(-1, -1)

	hud.set_score(score)
	hud.set_moves(moves_remaining)
	hud.set_target("在步数耗尽前达到 %d 分。" % TARGET_SCORE)
	hud.set_status("点击开始游戏，然后选择两个相邻方块尝试交换。")
	queue_redraw()


func _start_round() -> void:
	board = Match3Board.create_board(BOARD_COLUMNS, BOARD_ROWS, _get_piece_type_ids())
	score = 0
	moves_remaining = STARTING_MOVES
	is_round_running = true
	selected_cell = Vector2i(-1, -1)
	pointer_is_down = false
	pointer_down_cell = Vector2i(-1, -1)

	hud.set_score(score)
	hud.set_moves(moves_remaining)
	hud.set_target("在步数耗尽前达到 %d 分。" % TARGET_SCORE)
	hud.set_status("对局开始，选择两个相邻方块尝试交换。")
	if not _ensure_playable_board("opening"):
		return

	board_initialized.emit(board.get_grid_snapshot())
	extension_point_requested.emit(&"round_started", {
		"board_root": board_root,
		"effects_root": effects_root,
		"snapshot": board.get_grid_snapshot()
	})
	queue_redraw()


func _handle_board_click(pointer_position: Vector2) -> void:
	if not is_round_running or board == null:
		if board == null:
			hud.set_status("当前未开始，请点击开始游戏初始化棋盘。")
		else:
			hud.set_status("本局已结束，请点击重新开始开启新一局。")
		return

	var cell: Vector2i = _screen_to_cell(pointer_position)
	if cell == Vector2i(-1, -1):
		selected_cell = Vector2i(-1, -1)
		hud.set_status("已取消选择，请在棋盘区域内点击。")
		queue_redraw()
		return

	if not _has_selected_cell():
		selected_cell = cell
		hud.set_status("已选择（%d，%d），请再选择一个相邻方块。" % [cell.x, cell.y])
		queue_redraw()
		return

	if cell == selected_cell:
		selected_cell = Vector2i(-1, -1)
		hud.set_status("已取消当前选择。")
		queue_redraw()
		return

	var origin: Vector2i = selected_cell
	selected_cell = Vector2i(-1, -1)
	_attempt_swap(origin, cell)


func _attempt_swap(a: Vector2i, b: Vector2i) -> void:
	if board == null or swap_anim_busy:
		return
	var swap_delta := a - b
	if abs(swap_delta.x) + abs(swap_delta.y) != 1:
		return
	swap_anim_busy = true
	if not board.can_swap(a, b):
		_play_swap_preview(a, b, true)
		hud.set_status("交换无效，请选择能形成消除的相邻方块。")
		turn_resolved.emit({
			"accepted": false,
			"reason": "invalid_swap",
			"a": a,
			"b": b
		})
		swap_anim_busy = false
		queue_redraw()
		return

	_play_swap_preview(a, b, false)
	var result: Dictionary = board.swap_and_resolve(a, b)
	var removed_total: int = _count_removed_tiles(result)
	var gained_score: int = _calculate_score_gain(result)

	score += gained_score
	moves_remaining = maxi(moves_remaining - 1, 0)
	hud.set_score(score)
	hud.set_moves(moves_remaining)

	var status_message := "交换 %s -> %s 完成，消除 %d 个方块，获得 %d 分。" % [a, b, removed_total, gained_score]
	if result.get("deadlock", false):
		if _recover_from_deadlock("post_swap"):
			status_message = "棋盘已重新洗牌以恢复可行步，请继续游戏。"
		else:
			swap_anim_busy = false
			return
	hud.set_status(status_message)

	turn_resolved.emit({
		"accepted": true,
		"swap": result["swap"],
		"removed_total": removed_total,
		"score_gain": gained_score,
		"cascade_count": int(result["cascade_count"]),
		"deadlock": result.get("deadlock", false),
		"snapshot": board.get_grid_snapshot()
	})
	extension_point_requested.emit(&"swap_resolved", {
		"board_root": board_root,
		"effects_root": effects_root,
		"result": result
	})
	_play_removed_piece_effects(result)
	_play_piece_motion_effects(result)

	if score >= TARGET_SCORE:
		_finish_round(true, "已达成目标，还剩 %d 步。" % moves_remaining)
	elif moves_remaining <= 0:
		_finish_round(false, "步数已用尽，最终得分：%d。" % score)

	swap_anim_busy = false
	queue_redraw()


func _finish_round(success: bool, message: String) -> void:
	is_round_running = false
	selected_cell = Vector2i(-1, -1)
	hud.show_result(success, message)
	extension_point_requested.emit(&"round_finished", {
		"success": success,
		"message": message,
		"score": score,
		"moves_remaining": moves_remaining
	})
	queue_redraw()


func _ensure_playable_board(reason: String) -> bool:
	if board == null:
		return false
	if board.has_available_swaps():
		return true
	return _recover_from_deadlock(reason)


func _recover_from_deadlock(reason: String) -> bool:
	if board == null:
		return false
	var reshuffle: Dictionary = board.reshuffle_until_playable()
	extension_point_requested.emit(&"board_reshuffled", {
		"reason": reason,
		"result": reshuffle
	})
	if bool(reshuffle.get("success", false)):
		hud.set_status("棋盘已重新洗牌，新的布局可以继续操作。")
		queue_redraw()
		return true
	_finish_round(false, "棋盘恢复失败，请点击重新开始开启新一局。")
	return false


func _calculate_score_gain(result: Dictionary) -> int:
	var score_gain: int = 0
	var chains: Array = result.get("chains", [])
	for chain_index in range(chains.size()):
		var chain: Dictionary = chains[chain_index]
		var removed_count: int = int(chain.get("removed_count", 0))
		score_gain += removed_count * 100
		score_gain += chain_index * 25
	return score_gain


func _count_removed_tiles(result: Dictionary) -> int:
	var removed_total: int = 0
	var chains: Array = result.get("chains", [])
	for chain in chains:
		removed_total += int((chain as Dictionary).get("removed_count", 0))
	return removed_total


func _screen_to_cell(pointer_position: Vector2) -> Vector2i:
	if not board_rect.has_point(pointer_position):
		return Vector2i(-1, -1)

	var local_position: Vector2 = pointer_position - board_rect.position - Vector2(BOARD_PADDING, BOARD_PADDING)
	var column: int = int(floor(local_position.x / CELL_SIZE))
	var row: int = int(floor(local_position.y / CELL_SIZE))
	if column < 0 or column >= BOARD_COLUMNS or row < 0 or row >= BOARD_ROWS:
		return Vector2i(-1, -1)
	return Vector2i(column, row)


func _get_cell_rect(cell: Vector2i) -> Rect2:
	return Rect2(
		board_rect.position + Vector2(BOARD_PADDING, BOARD_PADDING) + Vector2(cell.x * CELL_SIZE, cell.y * CELL_SIZE),
		Vector2(CELL_SIZE, CELL_SIZE)
	)


func _has_selected_cell() -> bool:
	return selected_cell.x >= 0 and selected_cell.y >= 0


func _run_headless_validation() -> void:
	print("VALIDATION: begin")
	_on_start_requested()
	print("VALIDATION: round_started=%s board_ready=%s moves=%d" % [is_round_running, board != null, moves_remaining])

	var opening_swap: Dictionary = board.find_first_valid_swap()
	if opening_swap.is_empty():
		push_error("VALIDATION: no opening swap available")
		return
	_attempt_swap(opening_swap["a"], opening_swap["b"])
	print("VALIDATION: first_swap score=%d moves=%d running=%s" % [score, moves_remaining, is_round_running])

	if is_round_running:
		moves_remaining = 1
		hud.set_moves(moves_remaining)
		var finishing_swap: Dictionary = board.find_first_valid_swap()
		if finishing_swap.is_empty():
			var recovered: bool = _recover_from_deadlock("validation")
			print("VALIDATION: reshuffle recovered=%s" % recovered)
			finishing_swap = board.find_first_valid_swap()
		if finishing_swap.is_empty():
			push_error("VALIDATION: no finishing swap available")
			return
		_attempt_swap(finishing_swap["a"], finishing_swap["b"])

	print("VALIDATION: after_finish score=%d moves=%d running=%s" % [score, moves_remaining, is_round_running])
	_on_start_requested()
	print("VALIDATION: restart running=%s score=%d moves=%d" % [is_round_running, score, moves_remaining])


func _load_piece_textures() -> void:
	piece_textures.clear()
	var files: PackedStringArray = DirAccess.get_files_at(PIECE_TEXTURE_DIR)
	if files.is_empty():
		return
	files.sort()
	for file_name in files:
		if not file_name.ends_with(".png"):
			continue
		if not file_name.begins_with("item_"):
			continue
		var resource_path := "%s/%s" % [PIECE_TEXTURE_DIR, file_name]
		var texture := load(resource_path) as Texture2D
		if texture != null:
			piece_textures.append(texture)


func _get_piece_type_ids() -> Array[int]:
	if piece_textures.is_empty():
		return [0, 1, 2, 3, 4]
	var piece_type_ids: Array[int] = []
	for index in range(piece_textures.size()):
		piece_type_ids.append(index)
	return piece_type_ids


func _load_explosion_frames() -> void:
	explosion_frames_by_piece.clear()
	var directories: PackedStringArray = DirAccess.get_directories_at(EXPLOSION_TEXTURE_ROOT)
	if directories.is_empty():
		return
	directories.sort()
	for directory_name in directories:
		if not directory_name.begins_with(EXPLOSION_FOLDER_PREFIX):
			continue
		var piece_index_text := directory_name.trim_prefix(EXPLOSION_FOLDER_PREFIX)
		if not piece_index_text.is_valid_int():
			continue
		var piece_id := int(piece_index_text) - 1
		if piece_id < 0:
			continue
		var directory_path := "%s/%s" % [EXPLOSION_TEXTURE_ROOT, directory_name]
		var files: PackedStringArray = DirAccess.get_files_at(directory_path)
		if files.is_empty():
			continue
		files.sort()
		var frames := SpriteFrames.new()
		if not frames.has_animation("default"):
			frames.add_animation("default")
		frames.set_animation_loop("default", false)
		frames.set_animation_speed("default", EXPLOSION_ANIMATION_FPS)
		for file_name in files:
			if not file_name.ends_with(".png"):
				continue
			var texture_path := "%s/%s" % [directory_path, file_name]
			var texture := load(texture_path) as Texture2D
			if texture != null:
				frames.add_frame("default", texture)
		if frames.get_frame_count("default") > 0:
			explosion_frames_by_piece[piece_id] = frames


func _play_removed_piece_effects(result: Dictionary) -> void:
	if explosion_frames_by_piece.is_empty():
		return
	var chains: Array = result.get("chains", [])
	for chain_index in range(chains.size()):
		var chain: Dictionary = chains[chain_index]
		var removed_list: Array = chain.get("removed", [])
		for removed in removed_list:
			var removed_entry: Dictionary = removed
			var piece_id: int = int(removed_entry.get("piece", Match3Board.EMPTY))
			if not explosion_frames_by_piece.has(piece_id):
				continue
			var cell := Vector2i(int(removed_entry.get("x", -1)), int(removed_entry.get("y", -1)))
			if cell.x < 0 or cell.y < 0:
				continue
			var delay_seconds := float(chain_index) * EXPLOSION_CHAIN_DELAY
			_spawn_explosion_at_cell(piece_id, cell, delay_seconds)


func _spawn_explosion_at_cell(piece_id: int, cell: Vector2i, delay_seconds: float) -> void:
	var sprite_frames := explosion_frames_by_piece.get(piece_id) as SpriteFrames
	if sprite_frames == null:
		return
	var effect := AnimatedSprite2D.new()
	effect.name = "Explosion_%d_%d_%d" % [piece_id, cell.x, cell.y]
	effect.sprite_frames = sprite_frames
	effect.animation = "default"
	effect.position = _get_cell_rect(cell).get_center() - effects_root.position
	effect.z_index = 10
	effect.animation_finished.connect(effect.queue_free)
	effects_root.add_child(effect)
	if delay_seconds <= 0.0:
		effect.play()
		return
	effect.visible = false
	var timer := get_tree().create_timer(delay_seconds)
	timer.timeout.connect(func() -> void:
		if not is_instance_valid(effect):
			return
		effect.visible = true
		effect.play()
	)


func _on_pointer_down(pointer_position: Vector2) -> void:
	pointer_is_down = true
	pointer_down_position = pointer_position
	pointer_down_cell = _screen_to_cell(pointer_position)
	if pointer_down_cell != Vector2i(-1, -1):
		selected_cell = pointer_down_cell
		queue_redraw()


func _on_pointer_up(pointer_position: Vector2) -> void:
	if not pointer_is_down:
		return
	var released_cell := _screen_to_cell(pointer_position)
	var origin_cell := pointer_down_cell
	pointer_is_down = false
	pointer_down_cell = Vector2i(-1, -1)
	if origin_cell == Vector2i(-1, -1):
		return
	if released_cell == origin_cell:
		queue_redraw()
		return
	if released_cell != Vector2i(-1, -1) and origin_cell.distance_to(released_cell) == 1.0:
		selected_cell = Vector2i(-1, -1)
		_attempt_swap(origin_cell, released_cell)


func _on_pointer_motion(pointer_position: Vector2) -> void:
	if not pointer_is_down or pointer_down_cell == Vector2i(-1, -1):
		return
	var delta: Vector2 = pointer_position - pointer_down_position
	if delta.length() < DRAG_TRIGGER_DISTANCE:
		return
	var direction := Vector2i.ZERO
	if absf(delta.x) >= absf(delta.y):
		direction = Vector2i(1 if delta.x > 0.0 else -1, 0)
	else:
		direction = Vector2i(0, 1 if delta.y > 0.0 else -1)
	var origin := pointer_down_cell
	var target := origin + direction
	pointer_is_down = false
	pointer_down_cell = Vector2i(-1, -1)
	selected_cell = Vector2i(-1, -1)
	_attempt_swap(origin, target)


func _play_swap_preview(a: Vector2i, b: Vector2i, should_revert: bool) -> void:
	var a_piece: int = board.get_cell(a.x, a.y)
	var b_piece: int = board.get_cell(b.x, b.y)
	_spawn_piece_travel_effect(a_piece, a, b, 0.0, SWAP_MOVE_DURATION)
	_spawn_piece_travel_effect(b_piece, b, a, 0.0, SWAP_MOVE_DURATION)
	if should_revert:
		_spawn_piece_travel_effect(a_piece, b, a, SWAP_MOVE_DURATION, SWAP_MOVE_DURATION)
		_spawn_piece_travel_effect(b_piece, a, b, SWAP_MOVE_DURATION, SWAP_MOVE_DURATION)


func _play_piece_motion_effects(result: Dictionary) -> void:
	var chains: Array = result.get("chains", [])
	var base_delay: float = SWAP_MOVE_DURATION
	for chain_index in range(chains.size()):
		var chain: Dictionary = chains[chain_index]
		var chain_delay := base_delay + float(chain_index) * REFILL_MOVE_DURATION
		var drops: Array = chain.get("drops", [])
		for drop_item in drops:
			var drop: Dictionary = drop_item
			_spawn_piece_travel_effect(
				int(drop.get("piece", Match3Board.EMPTY)),
				drop.get("from", Vector2i.ZERO),
				drop.get("to", Vector2i.ZERO),
				chain_delay,
				REFILL_MOVE_DURATION
			)
		var spawned: Array = chain.get("spawned", [])
		for spawn_index in range(spawned.size()):
			var spawn_entry: Dictionary = spawned[spawn_index]
			var to_cell := Vector2i(int(spawn_entry.get("x", 0)), int(spawn_entry.get("y", 0)))
			var from_cell := Vector2i(to_cell.x, -1)
			_spawn_piece_travel_effect(
				int(spawn_entry.get("piece", Match3Board.EMPTY)),
				from_cell,
				to_cell,
				chain_delay,
				REFILL_MOVE_DURATION
			)


func _spawn_piece_travel_effect(piece_id: int, from_cell: Vector2i, to_cell: Vector2i, delay_seconds: float, duration: float) -> void:
	if piece_id == Match3Board.EMPTY:
		return
	var effect_node := _create_piece_effect_node(piece_id)
	if effect_node == null:
		return
	effect_node.position = _cell_to_effect_local_clamped(from_cell)
	effect_node.z_index = 5
	effects_root.add_child(effect_node)
	var tween := create_tween()
	tween.set_parallel(false)
	if delay_seconds > 0.0:
		tween.tween_interval(delay_seconds)
	tween.tween_property(effect_node, "position", _cell_to_effect_local_clamped(to_cell), duration)
	tween.finished.connect(effect_node.queue_free)


func _create_piece_effect_node(piece_id: int) -> Node2D:
	if not piece_textures.is_empty():
		var sprite := Sprite2D.new()
		sprite.texture = piece_textures[posmod(piece_id, piece_textures.size())]
		var source_size: Vector2 = sprite.texture.get_size()
		if source_size.x > 0.0 and source_size.y > 0.0:
			var target_size: float = CELL_SIZE * 0.8
			sprite.scale = Vector2.ONE * (target_size / maxf(source_size.x, source_size.y))
		return sprite
	var fallback := ColorRect.new()
	fallback.size = Vector2(CELL_SIZE * 0.62, CELL_SIZE * 0.62)
	fallback.position = -fallback.size * 0.5
	fallback.color = PIECE_COLORS[posmod(piece_id, PIECE_COLORS.size())]
	var wrapper := Node2D.new()
	wrapper.add_child(fallback)
	return wrapper


func _cell_to_effect_local(cell: Vector2i) -> Vector2:
	return _get_cell_rect(cell).get_center() - effects_root.position


func _cell_to_effect_local_clamped(cell: Vector2i) -> Vector2:
	var min_x := BOARD_PADDING + CELL_SIZE * 0.5
	var max_x := BOARD_PADDING + CELL_SIZE * (float(BOARD_COLUMNS) - 0.5)
	var min_y := BOARD_PADDING + CELL_SIZE * 0.5
	var max_y := BOARD_PADDING + CELL_SIZE * (float(BOARD_ROWS) - 0.5)
	var raw := Vector2(
		BOARD_PADDING + CELL_SIZE * (float(cell.x) + 0.5),
		BOARD_PADDING + CELL_SIZE * (float(cell.y) + 0.5)
	)
	raw.x = clampf(raw.x, min_x, max_x)
	raw.y = clampf(raw.y, min_y, max_y)
	return raw
