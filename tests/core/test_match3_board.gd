extends RefCounted

const Match3Board = preload("res://scripts/core/match3_board.gd")


func run() -> Array[String]:
	var failures: Array[String] = []
	_test_initial_generation_has_no_matches(failures)
	_test_initial_generation_has_available_swap(failures)
	_test_illegal_swap_is_rejected(failures)
	_test_legal_swap_resolves_and_reports_cascades(failures)
	_test_cascade_resolution_handles_multiple_rounds(failures)
	_test_deadlock_detection_and_reshuffle(failures)
	return failures


func _test_initial_generation_has_no_matches(failures: Array[String]) -> void:
	var board := Match3Board.create_board(8, 8, [0, 1, 2, 3, 4], 7)
	var matches := board.find_matches()
	if not matches.is_empty():
		failures.append("initial_generation_has_no_matches: expected empty matches, got %s" % [matches])


func _test_initial_generation_has_available_swap(failures: Array[String]) -> void:
	var board := Match3Board.create_board(8, 8, [0, 1, 2, 3, 4], 9)
	if not board.has_available_swaps():
		failures.append("initial_generation_has_available_swap: expected at least one legal opening swap")
	if board.find_first_valid_swap().is_empty():
		failures.append("initial_generation_has_available_swap: expected a concrete opening move")


func _test_illegal_swap_is_rejected(failures: Array[String]) -> void:
	var board := Match3Board.create_board(3, 3, [0, 1, 2], 1)
	board.set_grid_for_debug([
		[0, 1, 2],
		[1, 2, 0],
		[2, 0, 1]
	])

	var before := board.get_grid_snapshot()
	var result := board.swap_and_resolve(Vector2i(0, 0), Vector2i(1, 0))
	if result["accepted"]:
		failures.append("illegal_swap_is_rejected: expected accepted=false")
	if not result["reverted"]:
		failures.append("illegal_swap_is_rejected: expected reverted=true")
	if board.get_grid_snapshot() != before:
		failures.append("illegal_swap_is_rejected: board changed after rejected swap")


func _test_legal_swap_resolves_and_reports_cascades(failures: Array[String]) -> void:
	var board := Match3Board.create_board(3, 3, [0, 1, 2, 3], 2)
	board.set_grid_for_debug([
		[0, 1, 2],
		[1, 0, 2],
		[1, 2, 2]
	])

	var result := board.swap_and_resolve(Vector2i(1, 1), Vector2i(1, 2))
	if not result["accepted"]:
		failures.append("legal_swap_resolves_and_reports_cascades: expected accepted=true, got %s" % [result])
		return
	if result["cascade_count"] < 1:
		failures.append("legal_swap_resolves_and_reports_cascades: expected at least one cascade")
	if not board.find_matches().is_empty():
		failures.append("legal_swap_resolves_and_reports_cascades: board still contains matches after resolution")


func _test_cascade_resolution_handles_multiple_rounds(failures: Array[String]) -> void:
	var board := Match3Board.create_board(3, 4, [0, 1, 2, 3], 5)
	board.set_grid_for_debug([
		[0, 2, 1],
		[0, 3, 2],
		[1, 1, 1],
		[0, 2, 3]
	])

	var result := board.resolve_cascades()
	if result["cascade_count"] < 2:
		failures.append("cascade_resolution_handles_multiple_rounds: expected >= 2 cascades, got %s" % [result["cascade_count"]])
	if not board.find_matches().is_empty():
		failures.append("cascade_resolution_handles_multiple_rounds: board still contains matches after cascades")


func _test_deadlock_detection_and_reshuffle(failures: Array[String]) -> void:
	var board := Match3Board.create_board(4, 4, [0, 1, 2, 3], 5)
	board.set_grid_for_debug([
		[0, 1, 2, 3],
		[2, 3, 0, 1],
		[1, 0, 3, 2],
		[3, 2, 1, 0]
	])

	if board.has_available_swaps():
		failures.append("deadlock_detection_and_reshuffle: expected no available swaps in debug deadlock board")
	var reshuffle := board.reshuffle_until_playable()
	if not reshuffle["success"]:
		failures.append("deadlock_detection_and_reshuffle: expected reshuffle to recover a playable board")
	if not board.find_matches().is_empty():
		failures.append("deadlock_detection_and_reshuffle: reshuffled board should not contain opening matches")
	if not board.has_available_swaps():
		failures.append("deadlock_detection_and_reshuffle: reshuffled board should expose at least one legal swap")
