class_name Main
extends Node2D
## The short loop: title → one workday → timesheet → again. Reads the one
## button, steps the run, and logs every run to user://sessions.csv.
## --demo lets the calm bot play forever; --seed=N fixes the first day.

enum Screen { TITLE, PLAY, SCORE }

const TUNING_PATH := "res://data/tuning.tres"
const DEMO_SCORE_TIME := 3.0

var screen: Screen = Screen.TITLE
var run: Run
var demo := false
var session_path := "user://sessions.csv"

var _tuning: Tuning
var _office: Office
var _overlay: Node2D
var _bot: CatBot
var _cause := &""
var _screen_time := 0.0
var _was_held := false
var _rest := 0.0
var _seed := 0


func _ready() -> void:
	Controls.ensure()
	_tuning = load(TUNING_PATH)
	var args := OS.get_cmdline_args() + OS.get_cmdline_user_args()
	demo = demo or "--demo" in args
	_seed = int(Time.get_unix_time_from_system())
	for a in args:
		if a.begins_with("--seed="):
			_seed = a.trim_prefix("--seed=").to_int()
	_overlay = Node2D.new()
	_overlay.z_index = 10
	_overlay.draw.connect(_draw_overlay)
	add_child(_overlay)
	if demo:
		_start()


func _process(delta: float) -> void:
	tick(delta, Controls.held())


## One frame of the loop with the button state; tests call this directly.
func tick(dt: float, held: bool) -> void:
	_screen_time += dt
	if demo and screen == Screen.PLAY:
		held = _bot.decide(run)
	var press := held and not _was_held and _rest + 0.0001 >= _tuning.press_rest
	_rest = 0.0 if held else _rest + dt
	if screen == Screen.TITLE and held and not _was_held:
		press = true
	_was_held = held
	match screen:
		Screen.TITLE:
			if press:
				_start()
		Screen.PLAY:
			run.step(dt, held)
		Screen.SCORE:
			var ready := _screen_time + 0.0001 >= _tuning.result_lock
			if (press and ready) or (demo and _screen_time >= DEMO_SCORE_TIME):
				_start()
	_overlay.queue_redraw()


func _start() -> void:
	if _office != null:
		_office.queue_free()
	_seed += 1
	run = Run.new(_tuning, _seed)
	run.finished.connect(_on_finished)
	_bot = CatBot.new(_seed, &"calm") if demo else null
	_office = Office.new()
	add_child(_office)
	move_child(_office, 0)
	_office.setup(run, _seed)
	_show(Screen.PLAY)


func _on_finished(_score: int, cause: StringName) -> void:
	_cause = cause
	SessionLog.append(session_path, SessionLog.format_row(int(Time.get_unix_time_from_system()), run, cause))
	_show(Screen.SCORE)


func _show(next: Screen) -> void:
	screen = next
	_screen_time = 0.0


func _draw_overlay() -> void:
	match screen:
		Screen.TITLE:
			_overlay.draw_rect(Rect2(0, 0, 320, 180), Style.WALL)
			Style.title(_overlay, Vector2(0, 70), "BUSY CAT", 16, Style.INK, HORIZONTAL_ALIGNMENT_CENTER, 320)
			Style.text(_overlay, Vector2(0, 96), "HOLD to play  -  LET GO when the boss turns", Style.CALM, HORIZONTAL_ALIGNMENT_CENTER, 320)
			if int(_screen_time * 2.0) % 2 == 0:
				Style.text(_overlay, Vector2(0, 130), "PRESS TO START", Style.INK, HORIZONTAL_ALIGNMENT_CENTER, 320)
		Screen.SCORE:
			ResultTimesheet.paint(_overlay, run, _cause, _screen_time >= _tuning.result_lock and not demo)
