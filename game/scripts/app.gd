extends Node
## Root of the game: switches between the title, level select and a level.
## A brand-new player skips the menus and lands straight in level 1-1.

const Game := preload("res://scripts/game.gd")
const Title := preload("res://scripts/title.gd")
const LevelSelect := preload("res://scripts/level_select.gd")

var current: Node


func _ready() -> void:
	SaveData.load_data()
	Sfx.update_music()
	if SaveData.is_new:
		show_level(0)
	else:
		show_title()


func _swap(n: Node) -> void:
	if current:
		current.queue_free()
	current = n
	add_child(n)


func show_title() -> void:
	var t := Title.new()
	t.play.connect(func(): show_level(SaveData.next_level()))
	t.levels.connect(show_levels)
	_swap(t)


func show_levels() -> void:
	var s := LevelSelect.new()
	s.pick.connect(show_level)
	s.back.connect(show_title)
	_swap(s)


func show_level(i: int) -> void:
	var g := Game.new()
	g.level_index = i
	g.go_levels.connect(show_levels)
	g.go_level.connect(show_level)
	g.go_title.connect(show_title)
	_swap(g)


func _notification(what: int) -> void:
	# Go quiet while the game is in the background (a call, another app, or a
	# hidden browser tab) and come back when the player returns.
	if what == NOTIFICATION_APPLICATION_PAUSED:
		Sfx.set_background(true)
	elif what == NOTIFICATION_APPLICATION_RESUMED:
		Sfx.set_background(false)
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT and _is_phone_or_web():
		Sfx.set_background(true)
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		Sfx.set_background(false)
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		# Android back button: step back one screen.
		if current is Game:
			show_levels()
		elif current is LevelSelect:
			show_title()


func _is_phone_or_web() -> bool:
	return OS.has_feature("web") or OS.has_feature("mobile")
