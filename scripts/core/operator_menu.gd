class_name OperatorMenu
extends RefCounted
## The operator menu as plain state: which item is selected and what the
## arrows and the select key do. The view only draws it. Adapted from Quack.

enum Item { HOLD, DAY, VOLUME, MUSIC, SHAKE, SCREEN, FULLSCREEN, RESET, CLOSE }

var config: BoothConfig
var screen_count := 1
var selected: Item = Item.HOLD
## The reset item needs a second press; the first one only arms it.
var reset_armed := false
## Items left out of the menu: in a browser the window is the page's, so
## Display and Fullscreen would do nothing.
var hidden: Array[Item] = []
var _previous_move := Vector2.ZERO
var _was_pressed := false


func _init(booth_config: BoothConfig, screens := 1) -> void:
	config = booth_config
	screen_count = screens


## One frame of input. Returns what happened: &"" (nothing), &"changed"
## (a setting moved), &"reset" (the boards should be cleared) or &"close".
func tick(move: Vector2, pressed: bool) -> StringName:
	var step := _step(move)
	var just_pressed := pressed and not _was_pressed
	_was_pressed = pressed
	if step.y != 0:
		selected = wrapi(selected + step.y, 0, Item.size()) as Item
		while selected in hidden:
			selected = wrapi(selected + step.y, 0, Item.size()) as Item
		reset_armed = false
	if step.x != 0 and _change(step.x):
		return &"changed"
	if just_pressed:
		return _activate()
	return &""


## What is already held as the menu opens is not a choice in it: these arrows,
## and the select key until it is let go.
func ignore_held(arrows := Vector2.ZERO) -> void:
	_previous_move = arrows
	_was_pressed = true


## Only fresh arrow presses count, so holding an arrow moves one step.
func _step(move: Vector2) -> Vector2i:
	var now := Vector2i(signi(roundi(move.x)), signi(roundi(move.y)))
	var before := Vector2i(signi(roundi(_previous_move.x)), signi(roundi(_previous_move.y)))
	_previous_move = move
	return Vector2i(now.x if now.x != before.x else 0, now.y if now.y != before.y else 0)


func _change(direction: int) -> bool:
	match selected:
		Item.HOLD:
			config.toggle_boss = not config.toggle_boss
		Item.DAY:
			config.step_day_length(direction)
		Item.VOLUME:
			config.step_volume(direction)
		Item.MUSIC:
			config.music = not config.music
		Item.SHAKE:
			config.shake = not config.shake
		Item.SCREEN:
			config.step_screen(direction, screen_count)
		Item.FULLSCREEN:
			config.fullscreen = not config.fullscreen
		_:
			return false
	return true


func _activate() -> StringName:
	match selected:
		Item.RESET:
			if reset_armed:
				reset_armed = false
				return &"reset"
			reset_armed = true
			return &""
		Item.CLOSE:
			return &"close"
		Item.HOLD, Item.MUSIC, Item.SHAKE, Item.FULLSCREEN:
			_change(1)
			return &"changed"
	return &""


## The items on screen, in order.
func shown() -> Array[Item]:
	var items: Array[Item] = []
	for item in Item.size():
		if not item in hidden:
			items.append(item as Item)
	return items


## Label and value for each row, in order, indexed by Item.
func rows() -> Array:
	var c := config
	return [
		["Boss button", "press = hold" if c.toggle_boss else "hold"],
		["Workday", BoothConfig.length_text(c.day_length)],
		["Volume", "%d%%" % roundi(c.volume * 100.0)],
		["Music", "on" if c.music else "off"],
		["Screen shake", "on" if c.shake else "off"],
		["Display", "screen %d of %d" % [c.screen + 1, screen_count] if c.screen < screen_count else "screen %d (not connected)" % (c.screen + 1)],
		["Fullscreen", "on" if c.fullscreen else "off"],
		["Reset boards", "press again" if reset_armed else "all scores"],
		["Close", ""],
	]


## Which commit this booth runs: tools/export.sh writes res://build.txt
## ("<commit> <date>") into every export; the editor and tests have none.
static func build_label(text: String) -> String:
	var line := text.strip_edges()
	return "build " + line if line != "" else "not an exported build"


static func read_build_label() -> String:
	var path := "res://build.txt"
	return build_label(FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else "")
