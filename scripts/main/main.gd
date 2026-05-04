extends Node2D

signal board_initialized(snapshot: Array)
signal turn_resolved(summary: Dictionary)
signal extension_point_requested(hook: StringName, payload: Dictionary)

const BOARD_COLUMNS := 8
const BOARD_ROWS := 8
const BASE_CELL_SIZE := 58.0
const MIN_CELL_SIZE := 34.0
const BOARD_PADDING := 8.0
const BOARD_BG_COLOR := Color(0.04, 0.18, 0.29, 0.96)
const BOARD_GRID_COLOR := Color(0.12, 0.29, 0.42, 1.0)
const SELECT_COLOR := Color(0.98, 0.97, 0.75, 1.0)
const HINT_COLOR := Color(0.65, 1.0, 0.72, 0.95)
const PIECE_TEXTURE_PATHS := [
	"res://png/generated/items_ai/item_bear.png",
	"res://png/generated/items_ai/item_blue_monster.png",
	"res://png/generated/items_ai/item_chick.png",
	"res://png/generated/items_ai/item_fox.png",
	"res://png/generated/items_ai/item_frog.png",
	"res://png/generated/items_ai/item_star.png"
]
const OBSTACLE_VINE_TEXTURE_PATH := "res://png/generated/obstacles_ai/obstacle_vine.png"
const OBSTACLE_CRATE_TEXTURE_PATH := "res://png/generated/obstacles_ai/obstacle_crate.png"
const EXPLOSION_TEXTURE_ROOT := "res://png"
const EXPLOSION_FOLDER_PREFIX := "explosion_item_"
const EXPLOSION_ANIMATION_FPS := 20.0
const EXPLOSION_CHAIN_DELAY := 0.06
const DRAG_TRIGGER_DISTANCE := 18.0
const SWAP_MOVE_DURATION := 0.18
const REFILL_MOVE_DURATION := 0.28
const LEVEL_CHAPTER_CONFIG_PATH := "res://levels/forest_chapter.json"
const LEVEL_CONFIG_FALLBACK_PATH := "res://levels/level_003.json"
const DEFAULT_LEVEL_NUMBER := 1
const DEFAULT_GOAL_PIECES := [2, 0]
const DEFAULT_GOAL_AMOUNT := 8
const DEFAULT_BACKGROUND_TEXTURE_PATH := "res://png/new_png/9nid2w9ni.png"
const SAVE_PATH := "user://level_progress.cfg"
const BGM_PATH := "res://music/game_music.mp3"
const BUTTON_SFX_PATH := "res://music/Button.mp3"
const SWAP_SFX_PATH := "res://music/Drop.mp3"
const EXPLOSION_SFX_PATH := "res://music/Explosion.mp3"
const SUCCESS_SFX_PATH := "res://music/Cheers.mp3"
const FAIL_SFX_PATH := "res://music/Cash.mp3"
const PIECE_COLORS := [
	Color(0.97, 0.42, 0.40, 1.0),
	Color(0.98, 0.78, 0.34, 1.0),
	Color(0.35, 0.80, 0.53, 1.0),
	Color(0.34, 0.67, 0.97, 1.0),
	Color(0.68, 0.49, 0.93, 1.0)
]
const DEFAULT_STARTING_MOVES := 22
const DEFAULT_STARTING_SHUFFLES := 3
const DEFAULT_STARTING_SWAPS := 1
const DEFAULT_STARTING_HAMMERS := 2
const DEFAULT_STARTING_BOMBS := 1
const DEFAULT_STARTING_WANDS := 1
const TARGET_SCORE := 2200
const COMPACT_HEIGHT_THRESHOLD := 860.0
const TOUCH_POINTER_MOUSE := -1
const POINTER_NONE := -9999
const SPECIAL_LINE := "line"
const SPECIAL_BOMB := "bomb"

@onready var world_camera: Camera2D = %WorldCamera
@onready var board_root: Node2D = %BoardRoot
@onready var effects_root: Node2D = %EffectsRoot
@onready var hud: MatchHUD = $HudLayer/HudRoot/HUD

var board_rect: Rect2 = Rect2(Vector2.ZERO, Vector2.ZERO)
var board: Match3Board = null
var score: int = 0
var moves_remaining: int = DEFAULT_STARTING_MOVES
var current_level_number: int = DEFAULT_LEVEL_NUMBER
var max_level_number: int = DEFAULT_LEVEL_NUMBER
var level_number: int = DEFAULT_LEVEL_NUMBER
var goal_pieces: Array[int] = []
var goal_amount: int = DEFAULT_GOAL_AMOUNT
var background_texture_path: String = DEFAULT_BACKGROUND_TEXTURE_PATH
var obstacle_setup: Array[Dictionary] = []
var starting_moves: int = DEFAULT_STARTING_MOVES
var starting_shuffles: int = DEFAULT_STARTING_SHUFFLES
var starting_swaps: int = DEFAULT_STARTING_SWAPS
var starting_hammers: int = DEFAULT_STARTING_HAMMERS
var starting_bombs: int = DEFAULT_STARTING_BOMBS
var starting_wands: int = DEFAULT_STARTING_WANDS
var is_round_running: bool = false
var selected_cell: Vector2i = Vector2i(-1, -1)
var hint_cells: Array[Vector2i] = []
var validation_ran: bool = false
var piece_textures: Array[Texture2D] = []
var explosion_frames_by_piece: Dictionary = {}
var pointer_is_down: bool = false
var pointer_down_position: Vector2 = Vector2.ZERO
var pointer_down_cell: Vector2i = Vector2i(-1, -1)
var active_pointer_id: int = POINTER_NONE
var pointer_drag_consumed: bool = false
var swap_anim_busy: bool = false
var game_paused: bool = false
var cell_size: float = BASE_CELL_SIZE
var background_texture: Texture2D = null
var board_panel: Panel = null
var board_shadow: ColorRect = null
var cell_nodes: Dictionary = {}
var piece_nodes: Dictionary = {}
var obstacle_nodes: Dictionary = {}
var obstacles: Dictionary = {}
var obstacle_textures: Dictionary = {}
var swap_booster_mode: bool = false
var hammer_mode: bool = false
var bomb_mode: bool = false
var wand_mode: bool = false
var goal_remaining: Array[int] = []
var special_cells: Dictionary = {}
var shuffles_remaining: int = DEFAULT_STARTING_SHUFFLES
var swap_boosters_remaining: int = DEFAULT_STARTING_SWAPS
var hammers_remaining: int = DEFAULT_STARTING_HAMMERS
var bombs_remaining: int = DEFAULT_STARTING_BOMBS
var wands_remaining: int = DEFAULT_STARTING_WANDS
var best_stars: int = 0
var best_score: int = 0
var best_moves_remaining: int = 0
var bgm_player: AudioStreamPlayer = null
var sfx_players: Dictionary = {}


func _ready() -> void:
	_load_level_config()
	background_texture = _load_texture(background_texture_path)
	obstacle_textures["vine"] = _load_texture(OBSTACLE_VINE_TEXTURE_PATH)
	obstacle_textures["crate"] = _load_texture(OBSTACLE_CRATE_TEXTURE_PATH)
	_load_piece_textures()
	_load_explosion_frames()
	_setup_board_skin()
	if not _is_headless():
		_setup_audio()
	get_viewport().size_changed.connect(_sync_layout)
	hud.start_requested.connect(_on_start_requested)
	hud.restart_requested.connect(_on_restart_requested)
	hud.next_level_requested.connect(_on_next_level_requested)
	hud.pause_requested.connect(_on_pause_requested)
	hud.resume_requested.connect(_on_resume_requested)
	hud.booster_shuffle_requested.connect(_on_booster_shuffle_requested)
	hud.booster_swap_requested.connect(_on_booster_swap_requested)
	hud.booster_hammer_requested.connect(_on_booster_hammer_requested)
	hud.booster_bomb_requested.connect(_on_booster_bomb_requested)
	hud.booster_wand_requested.connect(_on_booster_wand_requested)
	_sync_layout()
	_load_level_progress()
	_prepare_idle_state()
	if not _is_headless():
		_play_bgm()
	if _is_headless() and not validation_ran:
		validation_ran = true
		call_deferred("_run_headless_validation")
	print("Main scene flow ready")


func _load_level_config() -> void:
	_apply_default_level_config()
	var config := _read_level_config_from_chapter(current_level_number)
	if config.is_empty():
		config = _read_single_level_config(LEVEL_CONFIG_FALLBACK_PATH)
	if config.is_empty():
		push_warning("Level config not found; using defaults.")
		return
	_apply_level_config(config)


func _read_level_config_from_chapter(requested_level: int) -> Dictionary:
	if not FileAccess.file_exists(LEVEL_CHAPTER_CONFIG_PATH):
		return {}
	var file := FileAccess.open(LEVEL_CHAPTER_CONFIG_PATH, FileAccess.READ)
	if file == null:
		return {}
	var parsed = JSON.parse_string(file.get_as_text())
	if not (parsed is Dictionary):
		return {}
	var chapter: Dictionary = parsed
	var levels: Array = chapter.get("levels", [])
	max_level_number = levels.size()
	for level_entry in levels:
		if not (level_entry is Dictionary):
			continue
		var config: Dictionary = level_entry
		if int(config.get("level_number", 0)) == requested_level:
			return config
	if not levels.is_empty() and levels[0] is Dictionary:
		return levels[0]
	return {}


func _read_single_level_config(config_path: String) -> Dictionary:
	if not FileAccess.file_exists(config_path):
		return {}
	var file := FileAccess.open(config_path, FileAccess.READ)
	if file == null:
		return {}
	var parsed = JSON.parse_string(file.get_as_text())
	if parsed is Dictionary:
		return parsed
	return {}


func _apply_level_config(config: Dictionary) -> void:
	level_number = int(config.get("level_number", level_number))
	current_level_number = level_number
	background_texture_path = str(config.get("background", background_texture_path))
	starting_moves = int(config.get("moves", starting_moves))

	var goals := config.get("goals", {}) as Dictionary
	goal_amount = int(goals.get("amount", goal_amount))
	goal_pieces.clear()
	var configured_pieces: Array = goals.get("pieces", DEFAULT_GOAL_PIECES)
	for piece_id in configured_pieces:
		goal_pieces.append(int(piece_id))

	var boosters := config.get("boosters", {}) as Dictionary
	starting_shuffles = int(boosters.get("shuffle", starting_shuffles))
	starting_swaps = int(boosters.get("swap", starting_swaps))
	starting_hammers = int(boosters.get("hammer", starting_hammers))
	starting_bombs = int(boosters.get("bomb", starting_bombs))
	starting_wands = int(boosters.get("wand", starting_wands))

	obstacle_setup.clear()
	var configured_obstacles: Array = config.get("obstacles", [])
	for obstacle in configured_obstacles:
		if not (obstacle is Dictionary):
			continue
		var entry: Dictionary = obstacle
		obstacle_setup.append({
			"cell": Vector2i(int(entry.get("x", 0)), int(entry.get("y", 0))),
			"type": str(entry.get("type", "crate"))
		})


func _apply_default_level_config() -> void:
	level_number = DEFAULT_LEVEL_NUMBER
	current_level_number = DEFAULT_LEVEL_NUMBER
	max_level_number = DEFAULT_LEVEL_NUMBER
	background_texture_path = DEFAULT_BACKGROUND_TEXTURE_PATH
	goal_amount = DEFAULT_GOAL_AMOUNT
	goal_pieces.clear()
	for piece_id in DEFAULT_GOAL_PIECES:
		goal_pieces.append(int(piece_id))
	starting_moves = DEFAULT_STARTING_MOVES
	starting_shuffles = DEFAULT_STARTING_SHUFFLES
	starting_swaps = DEFAULT_STARTING_SWAPS
	starting_hammers = DEFAULT_STARTING_HAMMERS
	starting_bombs = DEFAULT_STARTING_BOMBS
	starting_wands = DEFAULT_STARTING_WANDS
	obstacle_setup = [
		{"cell": Vector2i(1, 2), "type": "vine"},
		{"cell": Vector2i(6, 2), "type": "crate"},
		{"cell": Vector2i(2, 5), "type": "crate"},
		{"cell": Vector2i(5, 5), "type": "vine"}
	]


func _draw() -> void:
	var viewport_size := get_viewport_rect().size
	if background_texture != null:
		draw_texture_rect(background_texture, Rect2(Vector2.ZERO, viewport_size), false)
	else:
		draw_rect(Rect2(Vector2.ZERO, viewport_size), Color(0.12, 0.75, 0.86, 1.0), true)
		draw_circle(Vector2(90.0, 120.0), 160.0, Color(0.18, 0.66, 0.32, 0.72))
		draw_circle(Vector2(viewport_size.x - 50.0, 80.0), 120.0, Color(0.29, 0.76, 0.36, 0.62))

	if _has_selected_cell():
		draw_rect(_get_cell_rect(selected_cell).grow(-5.0), SELECT_COLOR, false, 4.0)
	elif not hint_cells.is_empty():
		for hint_cell in hint_cells:
			draw_rect(_get_cell_rect(hint_cell).grow(-7.0), HINT_COLOR, false, 3.0)


func _input(event: InputEvent) -> void:
	if game_paused or hud.is_modal_open():
		return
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
			_on_pointer_down(mouse_button.position, TOUCH_POINTER_MOUSE)
		else:
			_on_pointer_up(mouse_button.position, TOUCH_POINTER_MOUSE)
		return
	if event is InputEventMouseMotion:
		_on_pointer_motion((event as InputEventMouseMotion).position, TOUCH_POINTER_MOUSE)
		return
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			_on_pointer_down(touch.position, touch.index)
		else:
			_on_pointer_up(touch.position, touch.index)
		return
	if event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		_on_pointer_motion(drag.position, drag.index)


func _sync_layout() -> void:
	var viewport_size: Vector2 = get_viewport_rect().size
	var compact := viewport_size.y < COMPACT_HEIGHT_THRESHOLD or viewport_size.x < 460.0
	var top_reserved := 128.0 if compact else 170.0
	var bottom_reserved := 98.0 if compact else 122.0
	var horizontal_margin := 12.0 if compact else 20.0
	var available_size := Vector2(
		maxf(viewport_size.x - horizontal_margin * 2.0, 1.0),
		maxf(viewport_size.y - top_reserved - bottom_reserved, 1.0)
	)
	cell_size = floorf(minf(
		BASE_CELL_SIZE,
		minf(
			(available_size.x - BOARD_PADDING * 2.0) / float(BOARD_COLUMNS),
			(available_size.y - BOARD_PADDING * 2.0) / float(BOARD_ROWS)
		)
	))
	cell_size = maxf(cell_size, MIN_CELL_SIZE)
	var board_pixel_size: Vector2 = Vector2(
		float(BOARD_COLUMNS) * cell_size + BOARD_PADDING * 2.0,
		float(BOARD_ROWS) * cell_size + BOARD_PADDING * 2.0
	)
	var play_area_top := top_reserved
	var play_area_bottom := viewport_size.y - bottom_reserved
	var preferred_y := play_area_top + maxf((play_area_bottom - play_area_top - board_pixel_size.y) * 0.48, 0.0)
	board_rect = Rect2(
		Vector2((viewport_size.x - board_pixel_size.x) * 0.5, preferred_y),
		board_pixel_size
	)
	hud.set_compact_mode(compact)
	board_root.position = board_rect.position
	effects_root.position = board_rect.position
	world_camera.position = viewport_size * 0.5
	world_camera.zoom = Vector2.ONE
	_sync_board_skin()
	_sync_piece_nodes_from_board()
	queue_redraw()


func _on_start_requested() -> void:
	_play_sfx(BUTTON_SFX_PATH)
	if is_round_running:
		hud.set_status("本局进行中，请继续交换方块，或在结束后点击重新开始。")
		return
	_start_round()


func _on_restart_requested() -> void:
	_play_sfx(BUTTON_SFX_PATH)
	_start_round()


func _on_next_level_requested() -> void:
	_play_sfx(BUTTON_SFX_PATH)
	if not _has_next_level():
		hud.set_status("当前已经是本章节最后一关。")
		return
	current_level_number = level_number + 1
	_load_level_config()
	background_texture = _load_texture(background_texture_path)
	_load_level_progress()
	_start_round()


func _on_pause_requested() -> void:
	_play_sfx(BUTTON_SFX_PATH)
	if not is_round_running:
		return
	game_paused = true
	hud.show_pause()


func _on_resume_requested() -> void:
	_play_sfx(BUTTON_SFX_PATH)
	game_paused = false
	hud.show_running()


func _on_booster_shuffle_requested() -> void:
	_play_sfx(BUTTON_SFX_PATH)
	if board == null or not is_round_running or game_paused:
		hud.set_status("开始对局后才能使用洗牌。")
		return
	if shuffles_remaining <= 0:
		hud.set_status("洗牌道具已经用完。")
		return
	swap_booster_mode = false
	hammer_mode = false
	bomb_mode = false
	wand_mode = false
	if _recover_from_deadlock("booster_shuffle"):
		shuffles_remaining = maxi(shuffles_remaining - 1, 0)
		moves_remaining = maxi(moves_remaining - 1, 0)
		hud.set_moves(moves_remaining)
		_update_booster_counts()
		hud.set_status(_build_goal_status("已使用洗牌道具，剩余 %d 次。" % shuffles_remaining))
		_sync_piece_nodes_from_board()
		if moves_remaining <= 0 and not _is_level_complete():
			_finish_round(false, "步数已用尽，目标未完成，最终得分：%d。" % score)


func _on_booster_swap_requested() -> void:
	_play_sfx(BUTTON_SFX_PATH)
	if board == null or not is_round_running or game_paused:
		hud.set_status("开始对局后才能使用交换。")
		return
	if swap_boosters_remaining <= 0:
		hud.set_status("交换道具已经用完。")
		return
	swap_booster_mode = true
	hammer_mode = false
	bomb_mode = false
	wand_mode = false
	selected_cell = Vector2i(-1, -1)
	hud.set_status("交换道具已准备好，请依次点击两个相邻动物。")
	queue_redraw()


func _on_booster_hammer_requested() -> void:
	_play_sfx(BUTTON_SFX_PATH)
	if board == null or not is_round_running or game_paused:
		hud.set_status("开始对局后才能使用锤子。")
		return
	if hammers_remaining <= 0:
		hud.set_status("锤子道具已经用完。")
		return
	swap_booster_mode = false
	hammer_mode = true
	bomb_mode = false
	wand_mode = false
	selected_cell = Vector2i(-1, -1)
	hud.set_status("锤子已准备好，点击一个障碍物或棋子。无效点击不消耗次数。")
	queue_redraw()


func _on_booster_bomb_requested() -> void:
	_play_sfx(BUTTON_SFX_PATH)
	if board == null or not is_round_running or game_paused:
		hud.set_status("开始对局后才能使用爆破。")
		return
	if bombs_remaining <= 0:
		hud.set_status("爆破道具已经用完。")
		return
	swap_booster_mode = false
	bomb_mode = true
	hammer_mode = false
	wand_mode = false
	selected_cell = Vector2i(-1, -1)
	hud.set_status("爆破已准备好，点击一个格子清除周围 3x3 范围。")
	queue_redraw()


func _on_booster_wand_requested() -> void:
	_play_sfx(BUTTON_SFX_PATH)
	if board == null or not is_round_running or game_paused:
		hud.set_status("开始对局后才能使用魔法棒。")
		return
	if wands_remaining <= 0:
		hud.set_status("魔法棒已经用完。")
		return
	swap_booster_mode = false
	wand_mode = true
	hammer_mode = false
	bomb_mode = false
	selected_cell = Vector2i(-1, -1)
	hud.set_status("魔法棒已准备好，点击一个动物清除棋盘上所有同类动物。")
	queue_redraw()


func _prepare_idle_state() -> void:
	board = null
	score = 0
	moves_remaining = starting_moves
	shuffles_remaining = starting_shuffles
	swap_boosters_remaining = starting_swaps
	hammers_remaining = starting_hammers
	bombs_remaining = starting_bombs
	wands_remaining = starting_wands
	is_round_running = false
	game_paused = false
	selected_cell = Vector2i(-1, -1)
	hint_cells.clear()
	pointer_is_down = false
	pointer_down_cell = Vector2i(-1, -1)
	active_pointer_id = POINTER_NONE
	pointer_drag_consumed = false
	swap_booster_mode = false
	hammer_mode = false
	bomb_mode = false
	wand_mode = false
	special_cells.clear()
	_reset_goal_progress()

	hud.set_level(level_number)
	hud.set_score(score)
	hud.set_moves(moves_remaining)
	_sync_goal_counts()
	_update_booster_counts()
	hud.set_target("目标：收集熊和小鸡，并清除藤蔓/木箱。")
	hud.set_status("点击开始，进入第 %d 关。" % level_number)
	hud.show_idle()
	_sync_piece_nodes_from_board()
	queue_redraw()


func _start_round() -> void:
	board = Match3Board.create_board(BOARD_COLUMNS, BOARD_ROWS, _get_piece_type_ids())
	score = 0
	moves_remaining = starting_moves
	shuffles_remaining = starting_shuffles
	swap_boosters_remaining = starting_swaps
	hammers_remaining = starting_hammers
	bombs_remaining = starting_bombs
	wands_remaining = starting_wands
	is_round_running = true
	game_paused = false
	selected_cell = Vector2i(-1, -1)
	hint_cells.clear()
	pointer_is_down = false
	pointer_down_cell = Vector2i(-1, -1)
	active_pointer_id = POINTER_NONE
	pointer_drag_consumed = false
	swap_booster_mode = false
	hammer_mode = false
	bomb_mode = false
	wand_mode = false
	special_cells.clear()
	_setup_opening_obstacles()
	_reset_goal_progress()

	hud.set_level(level_number)
	hud.set_score(score)
	hud.set_moves(moves_remaining)
	_sync_goal_counts()
	_update_booster_counts()
	hud.set_target("目标：收集指定动物各 %d 个，清除 %d 个障碍。" % [goal_amount, obstacles.size()])
	hud.set_status(_build_goal_status("滑动相邻动物，凑齐三个即可消除。"))
	hud.show_running()
	if not _ensure_playable_board("opening"):
		return

	board_initialized.emit(board.get_grid_snapshot())
	extension_point_requested.emit(&"round_started", {
		"board_root": board_root,
		"effects_root": effects_root,
		"snapshot": board.get_grid_snapshot()
	})
	_sync_piece_nodes_from_board()
	_refresh_hint_cells()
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

	if hammer_mode:
		_use_hammer_on_cell(cell)
		return
	if bomb_mode:
		_use_bomb_on_cell(cell)
		return
	if wand_mode:
		_use_wand_on_cell(cell)
		return
	if swap_booster_mode:
		_handle_swap_booster_click(cell)
		return

	if not _has_selected_cell():
		hint_cells.clear()
		selected_cell = cell
		hud.set_status("已选择（%d，%d），请再选择一个相邻方块。" % [cell.x, cell.y])
		queue_redraw()
		return

	if cell == selected_cell:
		selected_cell = Vector2i(-1, -1)
		_refresh_hint_cells()
		hud.set_status("已取消当前选择。")
		queue_redraw()
		return

	var origin: Vector2i = selected_cell
	selected_cell = Vector2i(-1, -1)
	_attempt_swap(origin, cell)


func _handle_swap_booster_click(cell: Vector2i) -> void:
	if not _has_selected_cell():
		selected_cell = cell
		hud.set_status("交换道具：已选择第一个动物，请再点一个相邻动物。")
		queue_redraw()
		return
	if cell == selected_cell:
		selected_cell = Vector2i(-1, -1)
		hud.set_status("已取消交换道具选择。")
		queue_redraw()
		return
	var origin := selected_cell
	var delta := origin - cell
	if abs(delta.x) + abs(delta.y) != 1:
		hud.set_status("交换道具只能交换相邻动物，请重新选择第二个目标。")
		return
	selected_cell = Vector2i(-1, -1)
	_use_swap_booster(origin, cell)


func _use_swap_booster(a: Vector2i, b: Vector2i) -> void:
	swap_booster_mode = false
	var snapshot := board.get_grid_snapshot()
	var a_piece: int = int(snapshot[a.y][a.x])
	var b_piece: int = int(snapshot[b.y][b.x])
	snapshot[a.y][a.x] = b_piece
	snapshot[b.y][b.x] = a_piece
	_swap_special_markers(a, b)
	board.set_grid_for_debug(snapshot)
	var result: Dictionary = board.resolve_cascades()
	var removed_total: int = _count_removed_tiles(result)
	var gained_score := removed_total * 80
	score += gained_score
	swap_boosters_remaining = maxi(swap_boosters_remaining - 1, 0)
	moves_remaining = maxi(moves_remaining - 1, 0)
	hud.set_score(score)
	hud.set_moves(moves_remaining)
	_update_booster_counts()
	_collect_goal_pieces(result)
	_clear_specials_removed_by_result(result)
	_damage_obstacles_near_result(result)
	_sync_piece_nodes_from_board()
	_play_swap_preview(a, b, false)
	_play_removed_piece_effects(result)
	_play_piece_motion_effects(result)
	if removed_total > 0:
		_play_sfx(EXPLOSION_SFX_PATH)
	hud.set_status(_build_goal_status("交换道具已使用，消除 %d 个方块，剩余 %d 次。" % [removed_total, swap_boosters_remaining]))
	turn_resolved.emit({
		"accepted": true,
		"reason": "booster_swap",
		"swap": [a, b],
		"removed_total": removed_total,
		"score_gain": gained_score,
		"cascade_count": int(result.get("cascade_count", 0)),
		"snapshot": board.get_grid_snapshot()
	})
	if result.get("deadlock", false):
		_recover_from_deadlock("booster_swap")
	if _is_level_complete():
		_finish_round(true, "交换道具完成了最后目标，还剩 %d 步，得分 %d。" % [moves_remaining, score])
	elif moves_remaining <= 0:
		_finish_round(false, "步数已用尽，目标未完成，最终得分：%d。" % score)
	queue_redraw()


func _swap_special_markers(a: Vector2i, b: Vector2i) -> void:
	var a_key := _cell_key(a)
	var b_key := _cell_key(b)
	var a_has_special := special_cells.has(a_key)
	var b_has_special := special_cells.has(b_key)
	var a_special := str(special_cells.get(a_key, ""))
	var b_special := str(special_cells.get(b_key, ""))
	special_cells.erase(a_key)
	special_cells.erase(b_key)
	if b_has_special:
		special_cells[a_key] = b_special
	if a_has_special:
		special_cells[b_key] = a_special


func _attempt_swap(a: Vector2i, b: Vector2i) -> void:
	if board == null or swap_anim_busy or game_paused:
		return
	var swap_delta := a - b
	if abs(swap_delta.x) + abs(swap_delta.y) != 1:
		return
	swap_anim_busy = true
	if _is_special_swap(a, b):
		_play_sfx(SWAP_SFX_PATH)
		_play_swap_preview(a, b, false)
		_activate_special_swap(a, b)
		swap_anim_busy = false
		queue_redraw()
		return
	if not board.can_swap(a, b):
		_play_sfx(SWAP_SFX_PATH)
		_play_swap_preview(a, b, true)
		hud.set_status("交换无效，请选择能形成消除的相邻方块。")
		turn_resolved.emit({
			"accepted": false,
			"reason": "invalid_swap",
			"a": a,
			"b": b
		})
		swap_anim_busy = false
		_refresh_hint_cells()
		queue_redraw()
		return

	_play_sfx(SWAP_SFX_PATH)
	_play_swap_preview(a, b, false)
	var result: Dictionary = board.swap_and_resolve(a, b)
	var removed_total: int = _count_removed_tiles(result)
	var gained_score: int = _calculate_score_gain(result)

	score += gained_score
	moves_remaining = maxi(moves_remaining - 1, 0)
	hud.set_score(score)
	hud.set_moves(moves_remaining)
	_collect_goal_pieces(result)
	_clear_specials_removed_by_result(result)

	var status_message := "交换 %s -> %s 完成，消除 %d 个方块，获得 %d 分。" % [a, b, removed_total, gained_score]
	if result.get("deadlock", false):
		if _recover_from_deadlock("post_swap"):
			status_message = "棋盘已重新洗牌以恢复可行步，请继续游戏。"
		else:
			swap_anim_busy = false
			return
	hud.set_status(_build_goal_status(status_message))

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
	_damage_obstacles_near_result(result)
	var created_special := _create_special_from_result(result, b)
	_sync_piece_nodes_from_board()
	_play_removed_piece_effects(result)
	_play_piece_motion_effects(result)
	if removed_total > 0:
		_play_sfx(EXPLOSION_SFX_PATH)
	if created_special != "":
		hud.set_status(_build_goal_status("%s 已生成特殊动物。" % created_special))

	if _is_level_complete():
		_finish_round(true, "已完成收集和清障目标，还剩 %d 步，得分 %d。" % [moves_remaining, score])
	elif moves_remaining <= 0:
		_finish_round(false, "步数已用尽，目标未完成，最终得分：%d。" % score)
	else:
		_refresh_hint_cells()

	swap_anim_busy = false
	queue_redraw()


func _finish_round(success: bool, message: String) -> void:
	is_round_running = false
	game_paused = false
	selected_cell = Vector2i(-1, -1)
	hint_cells.clear()
	var stars := _calculate_round_stars(success)
	var record_updated := _update_level_progress(success, stars)
	var result_message := _build_result_message(success, message, stars, record_updated)
	hud.show_result(success, result_message, stars, _has_next_level())
	_play_sfx(SUCCESS_SFX_PATH if success else FAIL_SFX_PATH)
	extension_point_requested.emit(&"round_finished", {
		"success": success,
		"message": result_message,
		"stars": stars,
		"score": score,
		"moves_remaining": moves_remaining,
		"best_stars": best_stars,
		"best_score": best_score,
		"best_moves_remaining": best_moves_remaining
	})
	queue_redraw()


func _calculate_round_stars(success: bool) -> int:
	if not success:
		return 0
	var stars := 1
	if moves_remaining >= 6 or score >= 3200:
		stars += 1
	if moves_remaining >= 10 or score >= 4600:
		stars += 1
	return clampi(stars, 1, 3)


func _has_next_level() -> bool:
	return level_number < max_level_number


func _load_level_progress() -> void:
	best_stars = 0
	best_score = 0
	best_moves_remaining = 0
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) != OK:
		return
	var save_section := _get_save_section()
	best_stars = int(config.get_value(save_section, "best_stars", 0))
	best_score = int(config.get_value(save_section, "best_score", 0))
	best_moves_remaining = int(config.get_value(save_section, "best_moves_remaining", 0))


func _update_level_progress(success: bool, stars: int) -> bool:
	if not success:
		return false
	var changed := false
	if stars > best_stars:
		best_stars = stars
		changed = true
	if score > best_score:
		best_score = score
		changed = true
	if moves_remaining > best_moves_remaining:
		best_moves_remaining = moves_remaining
		changed = true
	if not changed:
		return false
	var config := ConfigFile.new()
	config.load(SAVE_PATH)
	var save_section := _get_save_section()
	config.set_value(save_section, "completed", true)
	config.set_value(save_section, "best_stars", best_stars)
	config.set_value(save_section, "best_score", best_score)
	config.set_value(save_section, "best_moves_remaining", best_moves_remaining)
	config.save(SAVE_PATH)
	return true


func _build_result_message(success: bool, message: String, stars: int, record_updated: bool) -> String:
	var record_text := "最佳：%s / %d 分 / 最多剩 %d 步" % [_format_star_text(best_stars), best_score, best_moves_remaining]
	if not success:
		return "%s\n%s" % [message, record_text]
	var prefix := "新纪录！" if record_updated else "挑战完成！"
	return "%s\n%s 本局：%s / %d 分 / 剩 %d 步\n%s" % [
		message,
		prefix,
		_format_star_text(stars),
		score,
		moves_remaining,
		record_text
	]


func _format_star_text(stars: int) -> String:
	var clamped := clampi(stars, 0, 3)
	var text := ""
	for index in range(3):
		text += "★" if index < clamped else "☆"
	return text


func _get_save_section() -> String:
	return "level_%d" % level_number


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
		special_cells.clear()
		hud.set_status("棋盘已重新洗牌，新的布局可以继续操作。")
		_sync_piece_nodes_from_board()
		queue_redraw()
		return true
	_finish_round(false, "棋盘恢复失败，请点击重新开始开启新一局。")
	return false


func _refresh_hint_cells() -> void:
	hint_cells.clear()
	if board == null or not is_round_running:
		return
	var hint := board.find_first_valid_swap()
	if hint.is_empty():
		return
	hint_cells.append(hint["a"] as Vector2i)
	hint_cells.append(hint["b"] as Vector2i)


func _setup_board_skin() -> void:
	if board_panel != null:
		return
	board_shadow = ColorRect.new()
	board_shadow.name = "BoardShadow"
	board_shadow.color = Color(0.02, 0.08, 0.12, 0.32)
	board_shadow.z_index = -3
	board_root.add_child(board_shadow)

	board_panel = Panel.new()
	board_panel.name = "BoardPanel"
	board_panel.z_index = -2
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = BOARD_BG_COLOR
	panel_style.border_color = Color(0.07, 0.35, 0.52, 1.0)
	panel_style.border_width_left = 5
	panel_style.border_width_top = 5
	panel_style.border_width_right = 5
	panel_style.border_width_bottom = 5
	panel_style.corner_radius_top_left = 10
	panel_style.corner_radius_top_right = 10
	panel_style.corner_radius_bottom_right = 10
	panel_style.corner_radius_bottom_left = 10
	board_panel.add_theme_stylebox_override("panel", panel_style)
	board_root.add_child(board_panel)

	for row in range(BOARD_ROWS):
		for column in range(BOARD_COLUMNS):
			var cell := Panel.new()
			cell.name = "Cell_%d_%d" % [column, row]
			cell.z_index = -1
			var style := StyleBoxFlat.new()
			style.bg_color = Color(0.05, 0.20, 0.31, 0.96) if (row + column) % 2 == 0 else Color(0.06, 0.24, 0.36, 0.96)
			style.border_color = BOARD_GRID_COLOR
			style.border_width_left = 1
			style.border_width_top = 1
			style.border_width_right = 1
			style.border_width_bottom = 1
			style.corner_radius_top_left = 5
			style.corner_radius_top_right = 5
			style.corner_radius_bottom_right = 5
			style.corner_radius_bottom_left = 5
			cell.add_theme_stylebox_override("panel", style)
			board_root.add_child(cell)
			cell_nodes[_cell_key(Vector2i(column, row))] = cell


func _sync_board_skin() -> void:
	if board_panel == null or board_rect.size == Vector2.ZERO:
		return
	board_panel.position = Vector2.ZERO
	board_panel.size = board_rect.size
	if board_shadow != null:
		board_shadow.position = Vector2(10.0, 12.0)
		board_shadow.size = board_rect.size
	for row in range(BOARD_ROWS):
		for column in range(BOARD_COLUMNS):
			var cell := Vector2i(column, row)
			var cell_panel := cell_nodes.get(_cell_key(cell)) as Panel
			if cell_panel == null:
				continue
			cell_panel.position = Vector2(BOARD_PADDING + column * cell_size, BOARD_PADDING + row * cell_size)
			cell_panel.size = Vector2(cell_size - 2.0, cell_size - 2.0)


func _sync_piece_nodes_from_board() -> void:
	for node in piece_nodes.values():
		if is_instance_valid(node):
			(node as Node).queue_free()
	piece_nodes.clear()
	_sync_obstacle_nodes()
	if board == null:
		return
	for row in range(BOARD_ROWS):
		for column in range(BOARD_COLUMNS):
			var piece_id: int = board.get_cell(column, row)
			if piece_id == Match3Board.EMPTY:
				continue
			var key := _cell_key(Vector2i(column, row))
			var piece_node := _create_piece_effect_node(piece_id, str(special_cells.get(key, "")))
			if piece_node == null:
				continue
			piece_node.name = "Piece_%d_%d" % [column, row]
			piece_node.position = _cell_to_board_local(Vector2i(column, row))
			piece_node.z_index = 2
			board_root.add_child(piece_node)
			piece_nodes[key] = piece_node


func _sync_obstacle_nodes() -> void:
	for node in obstacle_nodes.values():
		if is_instance_valid(node):
			(node as Node).queue_free()
	obstacle_nodes.clear()
	for key in obstacles.keys():
		var cell := _cell_from_key(str(key))
		var obstacle_type := str(obstacles[key])
		var texture := obstacle_textures.get(obstacle_type) as Texture2D
		if texture == null:
			continue
		var sprite := Sprite2D.new()
		sprite.name = "Obstacle_%s" % key
		sprite.texture = texture
		sprite.position = _cell_to_board_local(cell)
		sprite.z_index = 4
		var source_size := texture.get_size()
		if source_size.x > 0.0 and source_size.y > 0.0:
			sprite.scale = Vector2.ONE * ((cell_size * 0.9) / maxf(source_size.x, source_size.y))
		board_root.add_child(sprite)
		obstacle_nodes[key] = sprite


func _setup_opening_obstacles() -> void:
	obstacles.clear()
	for entry in obstacle_setup:
		var cell: Vector2i = entry.get("cell", Vector2i.ZERO)
		obstacles[_cell_key(cell)] = str(entry.get("type", "crate"))
	_sync_obstacle_nodes()
	_sync_goal_counts()


func _cell_to_board_local(cell: Vector2i) -> Vector2:
	return Vector2(
		BOARD_PADDING + cell_size * (float(cell.x) + 0.5),
		BOARD_PADDING + cell_size * (float(cell.y) + 0.5)
	)


func _update_booster_counts() -> void:
	hud.set_shuffle_count(shuffles_remaining)
	hud.set_swap_count(swap_boosters_remaining)
	hud.set_hammer_count(hammers_remaining)
	hud.set_bomb_count(bombs_remaining)
	hud.set_wand_count(wands_remaining)


func _sync_goal_counts() -> void:
	var counts: Array[int] = []
	for amount in goal_remaining:
		counts.append(amount)
	counts.append(obstacles.size())
	hud.set_goal_counts(counts)


func _is_special_swap(a: Vector2i, b: Vector2i) -> bool:
	return special_cells.has(_cell_key(a)) or special_cells.has(_cell_key(b))


func _activate_special_swap(a: Vector2i, b: Vector2i) -> void:
	var special_cell := a if special_cells.has(_cell_key(a)) else b
	var target_cell := b if special_cell == a else a
	var special_type := str(special_cells.get(_cell_key(special_cell), SPECIAL_LINE))
	var target_type := str(special_cells.get(_cell_key(target_cell), ""))
	var is_combo := target_type != ""
	var result := _resolve_special_combo(special_cell, target_cell, special_type, target_type) if is_combo else _resolve_special_clear(special_cell, target_cell, special_type)
	var removed_total: int = _count_removed_tiles(result)
	var gained_score: int = removed_total * (160 if is_combo else 120)

	score += gained_score
	moves_remaining = maxi(moves_remaining - 1, 0)
	hud.set_score(score)
	hud.set_moves(moves_remaining)
	_collect_goal_pieces(result)
	_clear_specials_removed_by_result(result)
	_damage_obstacles_near_result(result)
	_sync_piece_nodes_from_board()
	_play_removed_piece_effects(result)
	_play_piece_motion_effects(result)
	if removed_total > 0:
		_play_sfx(EXPLOSION_SFX_PATH)
	var label := _get_special_combo_label(special_type, target_type) if is_combo else _get_special_label(special_type)
	hud.set_status(_build_goal_status("%s 触发，清除了 %d 个方块，获得 %d 分。" % [label, removed_total, gained_score]))
	if result.get("deadlock", false):
		_recover_from_deadlock("special_swap")

	turn_resolved.emit({
		"accepted": true,
		"reason": "special_combo" if is_combo else "special_swap",
		"swap": [a, b],
		"removed_total": removed_total,
		"score_gain": gained_score,
		"cascade_count": int(result.get("cascade_count", 0)),
		"snapshot": board.get_grid_snapshot()
	})

	if _is_level_complete():
		_finish_round(true, "特殊动物完成了最后目标，还剩 %d 步，得分 %d。" % [moves_remaining, score])
	elif moves_remaining <= 0:
		_finish_round(false, "步数已用尽，目标未完成，最终得分：%d。" % score)


func _resolve_special_clear(special_cell: Vector2i, target_cell: Vector2i, special_type: String) -> Dictionary:
	var clear_cells := _get_special_clear_cells(special_cell, target_cell, special_type)
	return _resolve_explicit_clear(special_cell, target_cell, clear_cells, "special_clear")


func _resolve_special_combo(special_cell: Vector2i, target_cell: Vector2i, special_type: String, target_type: String) -> Dictionary:
	var clear_cells := _get_special_combo_clear_cells(special_cell, target_cell, special_type, target_type)
	return _resolve_explicit_clear(special_cell, target_cell, clear_cells, "special_combo")


func _resolve_explicit_clear(origin_cell: Vector2i, target_cell: Vector2i, clear_cells: Array[Vector2i], reason: String) -> Dictionary:
	var snapshot := board.get_grid_snapshot()
	var removed: Array[Dictionary] = []
	var removed_keys := {}
	for cell in clear_cells:
		var target: Vector2i = cell
		if target.x < 0 or target.x >= BOARD_COLUMNS or target.y < 0 or target.y >= BOARD_ROWS:
			continue
		var key := _cell_key(target)
		if removed_keys.has(key):
			continue
		removed_keys[key] = true
		var piece_id: int = int(snapshot[target.y][target.x])
		if piece_id == Match3Board.EMPTY:
			continue
		removed.append({
			"x": target.x,
			"y": target.y,
			"piece": piece_id
		})
		snapshot[target.y][target.x] = Match3Board.EMPTY
		special_cells.erase(key)
	board.set_grid_for_debug(snapshot)
	var drops := board.collapse_columns()
	var spawned := board.refill_board()
	var grid_after_settle := board.get_grid_snapshot()
	var cascade_result := board.resolve_cascades()
	var chains: Array[Dictionary] = [{
		"matches": [],
		"removed": removed,
		"removed_count": removed.size(),
		"drops": drops,
		"spawned": spawned,
		"grid_after": grid_after_settle
	}]
	chains.append_array(cascade_result.get("chains", []))
	return {
		"accepted": true,
		"reason": reason,
		"swap": [origin_cell, target_cell],
		"cascade_count": chains.size(),
		"chains": chains,
		"final_grid": board.get_grid_snapshot(),
		"deadlock": not board.has_available_swaps()
	}


func _get_special_combo_clear_cells(special_cell: Vector2i, target_cell: Vector2i, special_type: String, target_type: String) -> Array[Vector2i]:
	if special_type == SPECIAL_BOMB and target_type == SPECIAL_BOMB:
		return _get_square_clear_cells(special_cell, 2)
	if special_type == SPECIAL_LINE and target_type == SPECIAL_LINE:
		return _get_cross_clear_cells(special_cell, target_cell)
	var center := special_cell if special_type == SPECIAL_BOMB else target_cell
	return _get_wide_cross_clear_cells(center)


func _get_special_clear_cells(special_cell: Vector2i, target_cell: Vector2i, special_type: String) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	if special_type == SPECIAL_BOMB:
		return _get_square_clear_cells(special_cell, 1)
	var horizontal: bool = abs(target_cell.x - special_cell.x) >= abs(target_cell.y - special_cell.y)
	if horizontal:
		for x in range(BOARD_COLUMNS):
			cells.append(Vector2i(x, special_cell.y))
	else:
		for y in range(BOARD_ROWS):
			cells.append(Vector2i(special_cell.x, y))
	return cells


func _get_cross_clear_cells(a: Vector2i, b: Vector2i) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for x in range(BOARD_COLUMNS):
		cells.append(Vector2i(x, a.y))
	for y in range(BOARD_ROWS):
		cells.append(Vector2i(a.x, y))
	for x in range(BOARD_COLUMNS):
		cells.append(Vector2i(x, b.y))
	for y in range(BOARD_ROWS):
		cells.append(Vector2i(b.x, y))
	return cells


func _get_wide_cross_clear_cells(center: Vector2i) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for offset in range(-1, 2):
		for x in range(BOARD_COLUMNS):
			cells.append(Vector2i(x, center.y + offset))
		for y in range(BOARD_ROWS):
			cells.append(Vector2i(center.x + offset, y))
	return cells


func _get_square_clear_cells(center: Vector2i, radius: int) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for y in range(center.y - radius, center.y + radius + 1):
		for x in range(center.x - radius, center.x + radius + 1):
			cells.append(Vector2i(x, y))
	return cells


func _get_special_label(special_type: String) -> String:
	return "爆破动物" if special_type == SPECIAL_BOMB else "横竖消动物"


func _get_special_combo_label(special_type: String, target_type: String) -> String:
	if special_type == SPECIAL_BOMB and target_type == SPECIAL_BOMB:
		return "双爆破组合"
	if special_type == SPECIAL_LINE and target_type == SPECIAL_LINE:
		return "双横竖消组合"
	return "爆破横竖消组合"


func _create_special_from_result(result: Dictionary, preferred_cell: Vector2i) -> String:
	var first_chain := _get_first_chain(result)
	if first_chain.is_empty():
		return ""
	var removed_count := int(first_chain.get("removed_count", 0))
	if removed_count < 4:
		return ""
	var special_type := SPECIAL_BOMB if removed_count >= 5 else SPECIAL_LINE
	var target_cell := _pick_special_spawn_cell(first_chain, preferred_cell)
	if target_cell == Vector2i(-1, -1):
		return ""
	var key := _cell_key(target_cell)
	if board.get_cell(target_cell.x, target_cell.y) == Match3Board.EMPTY:
		return ""
	special_cells[key] = special_type
	return "爆破动物" if special_type == SPECIAL_BOMB else "横竖消动物"


func _get_first_chain(result: Dictionary) -> Dictionary:
	var chains: Array = result.get("chains", [])
	if chains.is_empty():
		return {}
	return chains[0] as Dictionary


func _pick_special_spawn_cell(chain: Dictionary, preferred_cell: Vector2i) -> Vector2i:
	var removed_list: Array = chain.get("removed", [])
	for removed in removed_list:
		var cell := Vector2i(int((removed as Dictionary).get("x", -1)), int((removed as Dictionary).get("y", -1)))
		if cell == preferred_cell:
			return preferred_cell
	if removed_list.is_empty():
		return Vector2i(-1, -1)
	var fallback: Dictionary = removed_list[0]
	return Vector2i(int(fallback.get("x", -1)), int(fallback.get("y", -1)))


func _reset_goal_progress() -> void:
	goal_remaining.clear()
	for _piece_id in goal_pieces:
		goal_remaining.append(goal_amount)


func _collect_goal_pieces(result: Dictionary) -> void:
	var collected := false
	var chains: Array = result.get("chains", [])
	for chain in chains:
		var removed_list: Array = (chain as Dictionary).get("removed", [])
		for removed in removed_list:
			var piece_id := int((removed as Dictionary).get("piece", Match3Board.EMPTY))
			collected = _collect_goal_piece(piece_id) or collected
	if collected:
		_sync_goal_counts()


func _collect_goal_piece(piece_id: int) -> bool:
	for index in range(goal_pieces.size()):
		if piece_id != int(goal_pieces[index]):
			continue
		if goal_remaining[index] <= 0:
			return false
		goal_remaining[index] = maxi(goal_remaining[index] - 1, 0)
		return true
	return false


func _clear_specials_removed_by_result(result: Dictionary) -> void:
	var chains: Array = result.get("chains", [])
	for chain in chains:
		var removed_list: Array = (chain as Dictionary).get("removed", [])
		for removed in removed_list:
			var cell := Vector2i(int((removed as Dictionary).get("x", -1)), int((removed as Dictionary).get("y", -1)))
			special_cells.erase(_cell_key(cell))


func _is_level_complete() -> bool:
	if not obstacles.is_empty():
		return false
	for amount in goal_remaining:
		if amount > 0:
			return false
	return true


func _build_goal_status(prefix: String = "") -> String:
	var pieces_left := 0
	for amount in goal_remaining:
		pieces_left += amount
	var target_text := "剩余目标：动物 %d，障碍 %d。" % [pieces_left, obstacles.size()]
	if prefix == "":
		return target_text
	return "%s %s" % [prefix, target_text]


func _damage_obstacles_near_result(result: Dictionary) -> void:
	var damaged := {}
	var chains: Array = result.get("chains", [])
	for chain in chains:
		var removed_list: Array = (chain as Dictionary).get("removed", [])
		for removed in removed_list:
			var cell := Vector2i(int((removed as Dictionary).get("x", -1)), int((removed as Dictionary).get("y", -1)))
			for direction in [Vector2i.ZERO, Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP, Vector2i.DOWN]:
				var target: Vector2i = cell + direction
				var key := _cell_key(target)
				if obstacles.has(key):
					damaged[key] = true
	for key in damaged.keys():
		obstacles.erase(key)
	if not damaged.is_empty():
		_sync_goal_counts()
		hud.set_status(_build_goal_status("附近障碍被清除了。"))


func _use_hammer_on_cell(cell: Vector2i) -> void:
	hammer_mode = false
	var key := _cell_key(cell)
	var used := false
	if obstacles.has(key):
		obstacles.erase(key)
		used = true
		_sync_goal_counts()
		hud.set_status(_build_goal_status("锤子敲碎了障碍物。"))
	elif board != null and board.get_cell(cell.x, cell.y) != Match3Board.EMPTY:
		var hammered_piece := board.get_cell(cell.x, cell.y)
		special_cells.erase(key)
		board.set_grid_for_debug(_grid_with_empty_cell(cell))
		var cascade_result := board.resolve_cascades()
		_collect_goal_piece(hammered_piece)
		_collect_goal_pieces(cascade_result)
		score += 100
		hud.set_score(score)
		_sync_goal_counts()
		used = true
		hud.set_status(_build_goal_status("锤子敲掉了一个棋子。"))
	else:
		hud.set_status("这里没有可敲击的目标。")
	if not used:
		queue_redraw()
		return
	hammers_remaining = maxi(hammers_remaining - 1, 0)
	moves_remaining = maxi(moves_remaining - 1, 0)
	hud.set_moves(moves_remaining)
	_update_booster_counts()
	_sync_piece_nodes_from_board()
	if _is_level_complete():
		_finish_round(true, "锤子完成了最后目标，还剩 %d 步，得分 %d。" % [moves_remaining, score])
	elif moves_remaining <= 0:
		_finish_round(false, "步数已用尽，目标未完成，最终得分：%d。" % score)
	queue_redraw()


func _use_bomb_on_cell(cell: Vector2i) -> void:
	bomb_mode = false
	var result := _resolve_explicit_clear(cell, cell, _get_square_clear_cells(cell, 1), "booster_bomb")
	var removed_total: int = _count_removed_tiles(result)
	if removed_total <= 0:
		hud.set_status("爆破范围内没有可清除的棋子。")
		queue_redraw()
		return

	bombs_remaining = maxi(bombs_remaining - 1, 0)
	moves_remaining = maxi(moves_remaining - 1, 0)
	var gained_score := removed_total * 110
	score += gained_score
	hud.set_score(score)
	hud.set_moves(moves_remaining)
	_update_booster_counts()
	_collect_goal_pieces(result)
	_clear_specials_removed_by_result(result)
	_damage_obstacles_near_result(result)
	_sync_piece_nodes_from_board()
	_play_removed_piece_effects(result)
	_play_piece_motion_effects(result)
	_play_sfx(EXPLOSION_SFX_PATH)
	hud.set_status(_build_goal_status("爆破道具清除了 %d 个方块，剩余 %d 次。" % [removed_total, bombs_remaining]))

	turn_resolved.emit({
		"accepted": true,
		"reason": "booster_bomb",
		"cell": cell,
		"removed_total": removed_total,
		"score_gain": gained_score,
		"cascade_count": int(result.get("cascade_count", 0)),
		"snapshot": board.get_grid_snapshot()
	})

	if result.get("deadlock", false):
		_recover_from_deadlock("booster_bomb")
	if _is_level_complete():
		_finish_round(true, "爆破完成了最后目标，还剩 %d 步，得分 %d。" % [moves_remaining, score])
	elif moves_remaining <= 0:
		_finish_round(false, "步数已用尽，目标未完成，最终得分：%d。" % score)
	queue_redraw()


func _use_wand_on_cell(cell: Vector2i) -> void:
	wand_mode = false
	var piece_id := board.get_cell(cell.x, cell.y)
	if piece_id == Match3Board.EMPTY:
		hud.set_status("这里没有可施法的动物。")
		queue_redraw()
		return
	var result := _resolve_explicit_clear(cell, cell, _get_same_piece_cells(piece_id), "booster_wand")
	var removed_total: int = _count_removed_tiles(result)
	if removed_total <= 0:
		hud.set_status("魔法棒没有找到同类动物。")
		queue_redraw()
		return

	wands_remaining = maxi(wands_remaining - 1, 0)
	moves_remaining = maxi(moves_remaining - 1, 0)
	var gained_score := removed_total * 90
	score += gained_score
	hud.set_score(score)
	hud.set_moves(moves_remaining)
	_update_booster_counts()
	_collect_goal_pieces(result)
	_clear_specials_removed_by_result(result)
	_damage_obstacles_near_result(result)
	_sync_piece_nodes_from_board()
	_play_removed_piece_effects(result)
	_play_piece_motion_effects(result)
	_play_sfx(EXPLOSION_SFX_PATH)
	hud.set_status(_build_goal_status("魔法棒清除了 %d 个同类动物，剩余 %d 次。" % [removed_total, wands_remaining]))

	turn_resolved.emit({
		"accepted": true,
		"reason": "booster_wand",
		"cell": cell,
		"piece": piece_id,
		"removed_total": removed_total,
		"score_gain": gained_score,
		"cascade_count": int(result.get("cascade_count", 0)),
		"snapshot": board.get_grid_snapshot()
	})

	if result.get("deadlock", false):
		_recover_from_deadlock("booster_wand")
	if _is_level_complete():
		_finish_round(true, "魔法棒完成了最后目标，还剩 %d 步，得分 %d。" % [moves_remaining, score])
	elif moves_remaining <= 0:
		_finish_round(false, "步数已用尽，目标未完成，最终得分：%d。" % score)
	queue_redraw()


func _get_same_piece_cells(piece_id: int) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for row in range(BOARD_ROWS):
		for column in range(BOARD_COLUMNS):
			if board.get_cell(column, row) == piece_id:
				cells.append(Vector2i(column, row))
	return cells


func _grid_with_empty_cell(cell: Vector2i) -> Array[Array]:
	var snapshot := board.get_grid_snapshot()
	if cell.y >= 0 and cell.y < snapshot.size() and cell.x >= 0 and cell.x < snapshot[cell.y].size():
		snapshot[cell.y][cell.x] = Match3Board.EMPTY
	return snapshot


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
	var column: int = int(floor(local_position.x / cell_size))
	var row: int = int(floor(local_position.y / cell_size))
	if column < 0 or column >= BOARD_COLUMNS or row < 0 or row >= BOARD_ROWS:
		return Vector2i(-1, -1)
	return Vector2i(column, row)


func _get_cell_rect(cell: Vector2i) -> Rect2:
	return Rect2(
		board_rect.position + Vector2(BOARD_PADDING, BOARD_PADDING) + Vector2(cell.x * cell_size, cell.y * cell_size),
		Vector2(cell_size, cell_size)
	)


func _has_selected_cell() -> bool:
	return selected_cell.x >= 0 and selected_cell.y >= 0


func _cell_key(cell: Vector2i) -> String:
	return "%d:%d" % [cell.x, cell.y]


func _cell_from_key(key: String) -> Vector2i:
	var parts := key.split(":")
	if parts.size() != 2:
		return Vector2i(-1, -1)
	return Vector2i(int(parts[0]), int(parts[1]))


func _is_headless() -> bool:
	return DisplayServer.get_name() == "headless"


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
	get_tree().quit()


func _load_piece_textures() -> void:
	piece_textures.clear()
	for resource_path in PIECE_TEXTURE_PATHS:
		var texture := _load_texture(resource_path)
		if texture != null:
			piece_textures.append(texture)
	if piece_textures.size() != PIECE_TEXTURE_PATHS.size():
		push_warning("Some piece textures failed to load; missing pieces will use color fallback.")


func _load_texture(resource_path: String) -> Texture2D:
	if ResourceLoader.exists(resource_path):
		var texture := load(resource_path) as Texture2D
		if texture != null:
			return texture
	var image := Image.new()
	if image.load(resource_path) != OK:
		return null
	return ImageTexture.create_from_image(image)


func _get_piece_type_ids() -> Array[int]:
	if piece_textures.is_empty():
		return [0, 1, 2, 3, 4]
	var piece_type_ids: Array[int] = []
	for index in range(piece_textures.size()):
		piece_type_ids.append(index)
	return piece_type_ids


func _setup_audio() -> void:
	bgm_player = AudioStreamPlayer.new()
	bgm_player.name = "BGMPlayer"
	add_child(bgm_player)
	_register_sfx(BUTTON_SFX_PATH)
	_register_sfx(SWAP_SFX_PATH)
	_register_sfx(EXPLOSION_SFX_PATH)
	_register_sfx(SUCCESS_SFX_PATH)
	_register_sfx(FAIL_SFX_PATH)


func _register_sfx(path: String) -> void:
	var stream := load(path) as AudioStream
	if stream == null:
		return
	var player := AudioStreamPlayer.new()
	player.name = path.get_file().get_basename().replace(" ", "_")
	player.stream = stream
	add_child(player)
	sfx_players[path] = player


func _play_bgm() -> void:
	if bgm_player == null:
		return
	var stream := load(BGM_PATH) as AudioStream
	if stream == null:
		return
	stream.set("loop", true)
	bgm_player.stream = stream
	bgm_player.volume_db = -10.0
	bgm_player.play()


func _play_sfx(path: String) -> void:
	var player := sfx_players.get(path) as AudioStreamPlayer
	if player == null:
		return
	player.stop()
	player.play()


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


func _on_pointer_down(pointer_position: Vector2, pointer_id: int) -> void:
	if pointer_is_down:
		return
	var down_cell := _screen_to_cell(pointer_position)
	if down_cell == Vector2i(-1, -1):
		return
	pointer_is_down = true
	pointer_down_position = pointer_position
	pointer_down_cell = down_cell
	active_pointer_id = pointer_id
	pointer_drag_consumed = false


func _on_pointer_up(pointer_position: Vector2, pointer_id: int) -> void:
	if not pointer_is_down or pointer_id != active_pointer_id:
		return
	var released_cell := _screen_to_cell(pointer_position)
	var origin_cell := pointer_down_cell
	pointer_is_down = false
	pointer_down_cell = Vector2i(-1, -1)
	active_pointer_id = POINTER_NONE
	if origin_cell == Vector2i(-1, -1):
		return
	if pointer_drag_consumed:
		pointer_drag_consumed = false
		return
	if released_cell == origin_cell:
		_handle_board_click(pointer_position)
		queue_redraw()
		return
	if released_cell != Vector2i(-1, -1) and origin_cell.distance_to(released_cell) == 1.0:
		selected_cell = Vector2i(-1, -1)
		_attempt_swap(origin_cell, released_cell)


func _on_pointer_motion(pointer_position: Vector2, pointer_id: int) -> void:
	if not pointer_is_down or pointer_id != active_pointer_id or pointer_down_cell == Vector2i(-1, -1):
		return
	if pointer_drag_consumed:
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
	active_pointer_id = POINTER_NONE
	pointer_drag_consumed = true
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


func _create_piece_effect_node(piece_id: int, special_type: String = "") -> Node2D:
	var wrapper := Node2D.new()
	if not piece_textures.is_empty():
		var sprite := Sprite2D.new()
		sprite.texture = piece_textures[posmod(piece_id, piece_textures.size())]
		var source_size: Vector2 = sprite.texture.get_size()
		if source_size.x > 0.0 and source_size.y > 0.0:
			var target_size: float = cell_size * 0.8
			sprite.scale = Vector2.ONE * (target_size / maxf(source_size.x, source_size.y))
		wrapper.add_child(sprite)
		_add_special_marker(wrapper, special_type)
		return wrapper
	var fallback := ColorRect.new()
	fallback.size = Vector2(cell_size * 0.62, cell_size * 0.62)
	fallback.position = -fallback.size * 0.5
	fallback.color = PIECE_COLORS[posmod(piece_id, PIECE_COLORS.size())]
	wrapper.add_child(fallback)
	_add_special_marker(wrapper, special_type)
	return wrapper


func _add_special_marker(parent: Node2D, special_type: String) -> void:
	if special_type == "":
		return
	var ring := Line2D.new()
	ring.name = "SpecialRing"
	ring.closed = true
	ring.width = 3.0
	ring.default_color = Color(1.0, 0.93, 0.25, 0.95) if special_type == SPECIAL_LINE else Color(1.0, 0.38, 0.55, 0.95)
	var radius := cell_size * (0.42 if special_type == SPECIAL_LINE else 0.48)
	for index in range(24):
		var angle := TAU * float(index) / 24.0
		ring.add_point(Vector2(cos(angle), sin(angle)) * radius)
	parent.add_child(ring)
	var badge := ColorRect.new()
	badge.name = "SpecialBadge"
	badge.size = Vector2(cell_size * 0.22, cell_size * 0.22)
	badge.position = Vector2(cell_size * 0.18, -cell_size * 0.42)
	badge.color = Color(1.0, 0.95, 0.25, 0.98) if special_type == SPECIAL_LINE else Color(1.0, 0.22, 0.32, 0.98)
	parent.add_child(badge)


func _cell_to_effect_local(cell: Vector2i) -> Vector2:
	return _get_cell_rect(cell).get_center() - effects_root.position


func _cell_to_effect_local_clamped(cell: Vector2i) -> Vector2:
	var min_x := BOARD_PADDING + cell_size * 0.5
	var max_x := BOARD_PADDING + cell_size * (float(BOARD_COLUMNS) - 0.5)
	var min_y := BOARD_PADDING + cell_size * 0.5
	var max_y := BOARD_PADDING + cell_size * (float(BOARD_ROWS) - 0.5)
	var raw := Vector2(
		BOARD_PADDING + cell_size * (float(cell.x) + 0.5),
		BOARD_PADDING + cell_size * (float(cell.y) + 0.5)
	)
	raw.x = clampf(raw.x, min_x, max_x)
	raw.y = clampf(raw.y, min_y, max_y)
	return raw
