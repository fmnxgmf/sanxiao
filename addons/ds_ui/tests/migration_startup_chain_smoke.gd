@tool
extends SceneTree

const GAME_APPLICATION_SCRIPT := preload("res://src/game/game_application.gd")


func _init() -> void:
	var app = GAME_APPLICATION_SCRIPT.new()
	get_root().add_child(app)
	await process_frame

	if not _expect(app.has_method("get_startup_stage"), "GameApplication should expose get_startup_stage for startup migration"):
		return
	if not _expect(app.has_method("get_startup_chain_status_text"), "GameApplication should expose startup chain status text"):
		return

	if app.has_method("set_prefer_legacy_bridge"):
		app.set_prefer_legacy_bridge(false)
	else:
		app.set("prefer_legacy_bridge", false)
	if app.has_method("set_enable_migrated_ui_bridge"):
		app.set_enable_migrated_ui_bridge(false)
	else:
		app.set("enable_migrated_ui_bridge", false)

	if not _expect(app.get_startup_stage() == "main_menu", "Startup should begin from main_menu"):
		return

	app.start_gameplay_stub()
	if not _expect(app.get_startup_stage() == "hall", "Starting gameplay should enter hall stage"):
		return

	app.try_enter_first_dungeon_from_hall()
	if not _expect(app.get_startup_stage() == "dungeon", "Validated hall entry should enter dungeon stage"):
		return

	app.return_to_hall_stub()
	if not _expect(app.get_startup_stage() == "hall", "Returning from dungeon should return hall stage"):
		return

	app.return_to_main_menu()
	if not _expect(app.get_startup_stage() == "main_menu", "Returning from hall should return main_menu stage"):
		return

	var status_text: String = str(app.get_startup_chain_status_text())
	if not _expect(status_text.find("Stage: main_menu") >= 0, "Startup chain status should report current stage"):
		return

	app.queue_free()
	await process_frame
	quit()


func _expect(condition: bool, message: String) -> bool:
	if condition:
		return true
	push_error(message)
	quit(1)
	return false
