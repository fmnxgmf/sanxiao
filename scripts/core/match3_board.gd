class_name Match3Board
extends RefCounted

const EMPTY := -1

var width: int
var height: int
var piece_types: Array[int]
var rng := RandomNumberGenerator.new()
var _grid: Array[Array] = []


static func create_board(board_width: int, board_height: int, available_piece_types: Array[int], rng_seed: int = -1) -> Match3Board:
	return Match3Board.new(board_width, board_height, available_piece_types, rng_seed)


func _init(board_width: int, board_height: int, available_piece_types: Array[int], rng_seed: int = -1) -> void:
	if board_width <= 0 or board_height <= 0:
		push_error("Board size must be positive.")
		width = 0
		height = 0
		piece_types = []
		return
	if available_piece_types.size() < 3:
		push_error("At least three piece types are required to avoid dead generation.")
		width = board_width
		height = board_height
		piece_types = available_piece_types.duplicate()
		return

	width = board_width
	height = board_height
	piece_types = available_piece_types.duplicate()
	if rng_seed >= 0:
		rng.seed = rng_seed
	else:
		rng.randomize()

	_grid.resize(height)
	for y in range(height):
		var row: Array[int] = []
		row.resize(width)
		_grid[y] = row

	_fill_initial_board()


func get_cell(x: int, y: int) -> int:
	if not _is_in_bounds(Vector2i(x, y)):
		return EMPTY
	return _grid[y][x]


func get_grid_snapshot() -> Array[Array]:
	var snapshot: Array[Array] = []
	snapshot.resize(height)
	for y in range(height):
		snapshot[y] = _grid[y].duplicate()
	return snapshot


func get_interface_assumptions() -> Dictionary:
	return {
		"coordinates": "Vector2i with zero-based x/y indexes",
		"pieces": "Integer ids. EMPTY is reserved as -1.",
		"swap_contract": "Caller must pass board-space neighbors; invalid swaps are rejected without side effects.",
		"resolution_contract": "swap_and_resolve returns cascade summaries only. UI, scoring, VFX, objectives, and animations stay outside this module.",
		"playable_contract": "Board generation avoids opening matches and retries until at least one legal swap exists."
	}


func set_grid_for_debug(grid: Array[Array]) -> void:
	if grid.is_empty():
		width = 0
		height = 0
		_grid = []
		return
	var expected_width := grid[0].size()
	if expected_width == 0:
		width = 0
		height = grid.size()
		_grid = []
		_grid.resize(height)
		for y in range(height):
			_grid[y] = []
		return
	height = grid.size()
	width = expected_width
	_grid = []
	_grid.resize(height)
	for y in range(height):
		if grid[y].size() != expected_width:
			push_error("Debug grid must be rectangular.")
			return
		_grid[y] = grid[y].duplicate()


func can_swap(a: Vector2i, b: Vector2i) -> bool:
	if not _are_adjacent(a, b):
		return false
	if not _is_in_bounds(a) or not _is_in_bounds(b):
		return false

	_swap_cells(a, b)
	var has_match := not find_matches().is_empty()
	_swap_cells(a, b)
	return has_match


func swap_and_resolve(a: Vector2i, b: Vector2i) -> Dictionary:
	var result := {
		"accepted": false,
		"reverted": false,
		"reason": "",
		"swap": [a, b],
		"cascade_count": 0,
		"chains": [],
		"final_grid": get_grid_snapshot()
	}

	if not _are_adjacent(a, b):
		result["reason"] = "not_adjacent"
		return result
	if not _is_in_bounds(a) or not _is_in_bounds(b):
		result["reason"] = "out_of_bounds"
		return result

	_swap_cells(a, b)
	var opening_matches := find_matches()
	if opening_matches.is_empty():
		_swap_cells(a, b)
		result["reverted"] = true
		result["reason"] = "no_match"
		result["final_grid"] = get_grid_snapshot()
		return result

	result["accepted"] = true
	result["reason"] = "resolved"
	var cascade_summary := resolve_cascades()
	result["cascade_count"] = cascade_summary["cascade_count"]
	result["chains"] = cascade_summary["chains"]
	result["deadlock"] = not has_available_swaps()
	result["final_grid"] = get_grid_snapshot()
	return result


func has_available_swaps() -> bool:
	return not find_first_valid_swap().is_empty()


func find_first_valid_swap() -> Dictionary:
	for y in range(height):
		for x in range(width):
			var origin := Vector2i(x, y)
			for direction in [Vector2i.RIGHT, Vector2i.DOWN]:
				var target: Vector2i = origin + direction
				if not _is_in_bounds(target):
					continue
				if can_swap(origin, target):
					return {
						"a": origin,
						"b": target
					}
	return {}


func reshuffle_until_playable(max_attempts: int = 32) -> Dictionary:
	if width <= 0 or height <= 0 or piece_types.size() < 3:
		return {
			"success": false,
			"attempts": 0,
			"reason": "invalid_configuration",
			"final_grid": get_grid_snapshot()
		}

	for attempt in range(1, max_attempts + 1):
		_generate_board_without_matches()
		if find_matches().is_empty() and has_available_swaps():
			return {
				"success": true,
				"attempts": attempt,
				"reason": "playable",
				"final_grid": get_grid_snapshot()
			}

	return {
		"success": false,
		"attempts": max_attempts,
		"reason": "no_playable_layout_found",
		"final_grid": get_grid_snapshot()
	}


func find_matches() -> Array[Dictionary]:
	var found := {}

	for y in range(height):
		var run_start := 0
		while run_start < width:
			var piece: int = _grid[y][run_start]
			var run_end := run_start + 1
			while run_end < width and _grid[y][run_end] == piece:
				run_end += 1
			if piece != EMPTY and run_end - run_start >= 3:
				for x in range(run_start, run_end):
					found[_cell_key(Vector2i(x, y))] = Vector2i(x, y)
			run_start = run_end

	for x in range(width):
		var run_start := 0
		while run_start < height:
			var piece: int = _grid[run_start][x]
			var run_end := run_start + 1
			while run_end < height and _grid[run_end][x] == piece:
				run_end += 1
			if piece != EMPTY and run_end - run_start >= 3:
				for y in range(run_start, run_end):
					found[_cell_key(Vector2i(x, y))] = Vector2i(x, y)
			run_start = run_end

	var matches: Array[Dictionary] = []
	for pos in found.values():
		matches.append({
			"x": pos.x,
			"y": pos.y,
			"piece": _grid[pos.y][pos.x]
		})
	return matches


func apply_matches(matches: Array[Dictionary]) -> Dictionary:
	var removed: Array[Dictionary] = []
	for entry in matches:
		var pos := Vector2i(entry["x"], entry["y"])
		if not _is_in_bounds(pos):
			continue
		var piece: int = _grid[pos.y][pos.x]
		if piece == EMPTY:
			continue
		removed.append({
			"x": pos.x,
			"y": pos.y,
			"piece": piece
		})
		_grid[pos.y][pos.x] = EMPTY

	return {
		"removed_count": removed.size(),
		"removed": removed
	}


func collapse_columns() -> Array[Dictionary]:
	var drops: Array[Dictionary] = []

	for x in range(width):
		var write_y := height - 1
		for y in range(height - 1, -1, -1):
			var piece: int = _grid[y][x]
			if piece == EMPTY:
				continue
			if write_y != y:
				_grid[write_y][x] = piece
				_grid[y][x] = EMPTY
				drops.append({
					"piece": piece,
					"from": Vector2i(x, y),
					"to": Vector2i(x, write_y)
				})
			write_y -= 1

		while write_y >= 0:
			_grid[write_y][x] = EMPTY
			write_y -= 1

	return drops


func refill_board() -> Array[Dictionary]:
	var spawned: Array[Dictionary] = []

	for x in range(width):
		for y in range(height):
			if _grid[y][x] != EMPTY:
				continue
			var piece: int = _pick_piece_for_cell(x, y)
			_grid[y][x] = piece
			spawned.append({
				"x": x,
				"y": y,
				"piece": piece
			})

	return spawned


func resolve_cascades() -> Dictionary:
	var chains: Array[Dictionary] = []

	while true:
		var matches := find_matches()
		if matches.is_empty():
			break

		var removal := apply_matches(matches)
		var drops := collapse_columns()
		var spawned := refill_board()
		chains.append({
			"matches": matches,
			"removed": removal["removed"],
			"removed_count": removal["removed_count"],
			"drops": drops,
			"spawned": spawned,
			"grid_after": get_grid_snapshot()
		})

	return {
		"cascade_count": chains.size(),
		"chains": chains,
		"final_grid": get_grid_snapshot()
	}


func _fill_initial_board() -> void:
	var reshuffle := reshuffle_until_playable()
	if not reshuffle["success"]:
		push_error("Unable to build a playable starting board.")


func _generate_board_without_matches() -> void:
	for y in range(height):
		for x in range(width):
			_grid[y][x] = _pick_piece_for_cell(x, y)


func _pick_piece_for_cell(x: int, y: int) -> int:
	var start_index := rng.randi_range(0, piece_types.size() - 1)
	for offset in range(piece_types.size()):
		var piece: int = piece_types[(start_index + offset) % piece_types.size()]
		if _would_create_match(x, y, piece):
			continue
		return piece

	return piece_types[start_index]


func _would_create_match(x: int, y: int, piece: int) -> bool:
	if x >= 2 and _grid[y][x - 1] == piece and _grid[y][x - 2] == piece:
		return true
	if y >= 2 and _grid[y - 1][x] == piece and _grid[y - 2][x] == piece:
		return true
	return false


func _swap_cells(a: Vector2i, b: Vector2i) -> void:
	var temp: int = _grid[a.y][a.x]
	_grid[a.y][a.x] = _grid[b.y][b.x]
	_grid[b.y][b.x] = temp


func _are_adjacent(a: Vector2i, b: Vector2i) -> bool:
	var delta := a - b
	return abs(delta.x) + abs(delta.y) == 1


func _is_in_bounds(pos: Vector2i) -> bool:
	return pos.x >= 0 and pos.x < width and pos.y >= 0 and pos.y < height


func _cell_key(pos: Vector2i) -> String:
	return "%s:%s" % [pos.x, pos.y]
