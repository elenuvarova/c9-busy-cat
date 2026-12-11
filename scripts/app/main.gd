class_name Main
extends Node2D
## The short loop: title → join → one workday → timesheet → again. Reads the
## two buttons, steps the run, and logs every run to user://sessions.csv.
## Whoever presses on the title plays that side; the other side has join_wait
## seconds to press, then a bot takes it (and any press later takes it back).
## --demo lets two bots play forever; --seed=N fixes the bots' first seed;
## --grey draws grey shapes instead of sprites.

enum Screen { TITLE, JOIN, PLAY, SCORE }

const TUNING_PATH := "res://data/tuning.tres"
const DEMO_SCORE_TIME := 3.0

var screen: Screen = Screen.TITLE
var run: Run
var demo := false
var session_path := "user://sessions.csv"
## Which sides a person plays this day; the others are bots.
var human_cat := false
var human_boss := false

var _tuning: Tuning
var _office: Office
var _overlay: Node2D
var _cat_bot: CatBot
var _boss_bot: BossBot
var _cause := &""
var _screen_time := 0.0
var _was := {cat = false, boss = false}
var _rest := {cat = 0.0, boss = 0.0}
## Mouse and touch points held down, by id: true for the boss's (left) half.
var _points := {}
var _seed := 0
## Bot levels; --cat=novice|calm|expert and --boss=weak|average|strong set them
## (handy for checking a moment, such as the ×5 party, in the demo).
var _cat_skill := &"calm"
var _boss_skill := &"average"


func _ready() -> void:
	Controls.ensure()
	_tuning = load(TUNING_PATH)
	var args := OS.get_cmdline_args() + OS.get_cmdline_user_args()
	demo = demo or "--demo" in args
	SpriteBook.grey = "--grey" in args
	_seed = int(Time.get_unix_time_from_system())
	for a in args:
		if a.begins_with("--seed="):
			_seed = a.trim_prefix("--seed=").to_int()
		if a.begins_with("--cat=") and StringName(a.trim_prefix("--cat=")) in CatBot.SKILLS:
			_cat_skill = StringName(a.trim_prefix("--cat="))
		if a.begins_with("--boss=") and StringName(a.trim_prefix("--boss=")) in BossBot.SKILLS:
			_boss_skill = StringName(a.trim_prefix("--boss="))
	_overlay = Node2D.new()
	_overlay.z_index = 10
	_overlay.draw.connect(_draw_overlay)
	add_child(_overlay)
	if demo:
		_start()


func _process(delta: float) -> void:
	tick(delta, Controls.cat_held() or _point_held(false), Controls.boss_held() or _point_held(true))


func _input(event: InputEvent) -> void:
	var half := get_viewport().get_visible_rect().size.x / 2.0
	if event is InputEventScreenTouch:
		if event.pressed:
			_points[event.index] = event.position.x < half
		else:
			_points.erase(event.index)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_points[-1] = event.position.x < half
		else:
			_points.erase(-1)


func _point_held(boss_side: bool) -> bool:
	for id in _points:
		if _points[id] == boss_side:
			return true
	return false


## One frame of the loop with both buttons; tests call this directly.
func tick(dt: float, cat_held: bool, boss_held: bool) -> void:
	_screen_time += dt
	var cat_press := _pressed(&"cat", cat_held, dt)
	var boss_press := _pressed(&"boss", boss_held, dt)
	match screen:
		Screen.TITLE:
			if cat_press.edge or boss_press.edge:
				human_cat = cat_press.edge
				human_boss = boss_press.edge
				if human_cat and human_boss:
					_start()
				else:
					_show(Screen.JOIN)
		Screen.JOIN:
			human_cat = human_cat or cat_press.edge
			human_boss = human_boss or boss_press.edge
			if (human_cat and human_boss) or _screen_time + 0.0001 >= _tuning.join_wait:
				_start()
		Screen.PLAY:
			# Pressing the bot's button takes that side over.
			if cat_press.edge and not human_cat and not demo:
				human_cat = true
			if boss_press.edge and not human_boss and not demo:
				human_boss = true
			_office.bot_cat = not human_cat
			_office.bot_boss = not human_boss
			var cat_down := cat_held if human_cat else _cat_bot.decide(run, dt)
			var boss_down := boss_held if human_boss else _boss_bot.decide(run, dt)
			run.step(dt, cat_down, boss_down)
		Screen.SCORE:
			var ready := _screen_time + 0.0001 >= _tuning.result_lock
			if ready and (cat_press.rested or boss_press.rested):
				human_cat = human_cat or cat_press.rested
				human_boss = human_boss or boss_press.rested
				_start()
			elif demo and _screen_time >= DEMO_SCORE_TIME:
				_start()
	_overlay.queue_redraw()


## edge: pressed this frame; rested: pressed after the button was up for press_rest.
func _pressed(side: StringName, held: bool, dt: float) -> Dictionary:
	var edge: bool = held and not _was[side]
	var rested: bool = edge and _rest[side] + 0.0001 >= _tuning.press_rest
	_rest[side] = 0.0 if held else _rest[side] + dt
	_was[side] = held
	return {edge = edge, rested = rested}


func _start() -> void:
	if _office != null:
		_office.queue_free()
	_seed += 1
	if demo:
		human_cat = false
		human_boss = false
	run = Run.new(_tuning)
	run.finished.connect(_on_finished)
	_cat_bot = CatBot.new(_seed, _cat_skill)
	_boss_bot = BossBot.new(_seed, _boss_skill)
	_office = Office.new()
	add_child(_office)
	move_child(_office, 0)
	_office.setup(run, _seed)
	_office.bot_cat = not human_cat
	_office.bot_boss = not human_boss
	_show(Screen.PLAY)


func _on_finished(_score: int, cause: StringName) -> void:
	_cause = cause
	SessionLog.append(session_path, SessionLog.format_row(int(Time.get_unix_time_from_system()), run, cause, mode()))
	if cause == &"idle":
		human_cat = false
		human_boss = false
	_show(Screen.SCORE)


## Who plays this day, for the log and the timesheet.
func mode() -> StringName:
	if demo:
		return &"demo"
	if human_cat and human_boss:
		return &"duel"
	return &"cat_vs_bot" if human_cat else &"boss_vs_bot"


func _show(next: Screen) -> void:
	screen = next
	_screen_time = 0.0


func _draw_overlay() -> void:
	match screen:
		Screen.TITLE, Screen.JOIN:
			_draw_title()
		Screen.SCORE:
			ResultTimesheet.paint(_overlay, run, _cause, _screen_time >= _tuning.result_lock and not demo, mode())


## The two sides, each above its own button: press yours to play it.
func _draw_title() -> void:
	# The office itself, dimmed, with each player's character over their button.
	if SpriteBook.draw_prop(_overlay, &"room", Vector2.ZERO, Color(0.55, 0.55, 0.6)):
		SpriteBook.draw(_overlay, &"boss_look", Vector2(34, 184), 0.0)
		SpriteBook.draw(_overlay, &"cat_party", Vector2(282, 180), _screen_time)
	else:
		_overlay.draw_rect(Rect2(0, 0, 320, 180), Style.WALL)
		_overlay.draw_rect(Rect2(160, 0, 160, 180), Style.FLOOR)
	SpriteBook.draw_frame(_overlay, &"note", Rect2(88, 6, 144, 36))
	Style.title(_overlay, Vector2(0, 25), "BUSY CAT", 16, Style.INK, HORIZONTAL_ALIGNMENT_CENTER, 320)
	Style.text(_overlay, Vector2(0, 37), "a duel at the office", Style.CALM, HORIZONTAL_ALIGNMENT_CENTER, 320)
	var blink := int(_screen_time * 2.0) % 2 == 0
	_draw_side(Vector2(58, 56), "< BOSS", "HOLD = look", "catch it 3 times", human_boss, blink)
	_draw_side(Vector2(162, 56), "CAT >", "TAP = party", "stop if he looks", human_cat, blink)
	if screen == Screen.JOIN:
		var left := maxf(_tuning.join_wait - _screen_time, 0.0)
		SpriteBook.draw_frame(_overlay, &"note", Rect2(70, 155, 180, 15))
		Style.text(_overlay, Vector2(0, 166), "second player? press now  %d" % ceili(left), Style.DANGER, HORIZONTAL_ALIGNMENT_CENTER, 320)
	else:
		SpriteBook.draw_frame(_overlay, &"note", Rect2(70, 155, 180, 15))
		Style.text(_overlay, Vector2(0, 166), "alone? a bot plays the other", Style.CALM, HORIZONTAL_ALIGNMENT_CENTER, 320)


## One side's card: its name, its button, its goal and, while joining, READY.
func _draw_side(at: Vector2, name: String, verb: String, goal: String, joined: bool, blink: bool) -> void:
	const W := 100.0
	if not SpriteBook.draw_frame(_overlay, &"note", Rect2(at, Vector2(W, 64))):
		_overlay.draw_rect(Rect2(at, Vector2(W, 64)), Style.PAPER)
	Style.title(_overlay, at + Vector2(0, 16), name, 8, Style.ACCENT if joined else Style.INK, HORIZONTAL_ALIGNMENT_CENTER, W)
	Style.text(_overlay, at + Vector2(0, 31), verb, Style.INK, HORIZONTAL_ALIGNMENT_CENTER, W)
	Style.text(_overlay, at + Vector2(0, 44), goal, Style.CALM, HORIZONTAL_ALIGNMENT_CENTER, W)
	if screen == Screen.JOIN:
		var tag := "READY" if joined else ("press to join" if blink else "")
		Style.text(_overlay, at + Vector2(0, 58), tag, Style.ACCENT if joined else Style.DANGER, HORIZONTAL_ALIGNMENT_CENTER, W)
