extends SceneTree

const TestMatch3Board = preload("res://tests/core/test_match3_board.gd")


func _init() -> void:
	var failures := TestMatch3Board.new().run()
	if failures.is_empty():
		print("PASS test_match3_board")
		quit(0)
		return

	push_error("FAIL test_match3_board")
	for failure in failures:
		push_error(failure)
	quit(1)
