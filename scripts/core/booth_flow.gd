class_name BoothFlow
extends RefCounted
## Screen order and timing for the two-button booth, with no nodes. Adapted
## from Quack's one-button flow: attract → join → the day → timesheet → name
## (the winner only, a person only) → board → attract.
##
## Two tables: the cats of the day by FUN, and the boss of the day for the
## fastest firing (score = office minutes left before 18:00).

enum Screen { ATTRACT, JOIN, PLAY, RESULT, NAME, BOARD }
## What the attract screen shows: the title, the bots' day on its own, or the board.
enum AttractPhase { TITLE, DEMO, BOARD }

signal screen_changed(screen: Screen)
signal name_confirmed(side: StringName, name: String, value: int)

const _EPS := 0.0001
const SIDES: Array[StringName] = [&"cat", &"boss"]
## Rows on the cats' board; the boss board has a single row.
const CAT_ROWS := 5

var screen: Screen = Screen.ATTRACT
var screen_time := 0.0
## Which sides a person plays; the others are bots.
var human_cat := false
var human_boss := false
var last_score := 0
## The part of last_score the person at the cat's button made, and whether a firing is the
## boss player's own (a side taken over from the bot mid-day).
var own_score := 0
var own_firing := true
var last_cause: StringName = &""
## Office minutes left at a firing, else 0.
var last_minutes_left := 0
## Which side signs the board on the name screen: &"cat", &"boss" or empty.
var name_side: StringName = &""
## The name being spun on the name screen.
var spin: NameSpin
var name_text: String:
	get:
		return spin.name() if spin != null else "AAA"
## The attract screen shows the board by itself; false while the board has
## its own window on a second monitor.
var inline_board := true

var _tuning: Tuning
var _cats: ScoreTable
var _bosses: ScoreTable
var _today_start := 0
var _idle_time := 0.0
## The winner's button as last seen on the name screen.
var _name_held := false
var _was := {cat = true, boss = true}
## Seconds each button has been up on this screen, and whether it is taken yet.
var _rest := {cat = 0.0, boss = 0.0}
var _armed := {cat = true, boss = true}


func _init(tuning: Tuning, cats: ScoreTable, bosses: ScoreTable) -> void:
	_tuning = tuning
	_cats = cats
	_bosses = bosses


func tick(dt: float, cat_held: bool, boss_held: bool) -> void:
	var delta := maxf(dt, 0.0)
	screen_time += delta
	# Joining and taking over a bot's side go by the plain press: that button
	# was not used on this screen yet. Everything else waits for a rested one.
	var cat_edge: bool = cat_held and not _was.cat
	var boss_edge: bool = boss_held and not _was.boss
	var cat := _press(&"cat", cat_held, delta)
	var boss := _press(&"boss", boss_held, delta)
	match screen:
		Screen.ATTRACT:
			if cat or boss:
				human_cat = cat
				human_boss = boss
				_show(Screen.PLAY if cat and boss else Screen.JOIN)
		Screen.JOIN:
			human_cat = human_cat or cat_edge
			human_boss = human_boss or boss_edge
			if (human_cat and human_boss) or screen_time + _EPS >= _tuning.join_wait:
				_show(Screen.PLAY)
		Screen.PLAY:
			# A press on the bot's button takes that side over.
			human_cat = human_cat or cat_edge
			human_boss = human_boss or boss_edge
		Screen.RESULT:
			if screen_time + _EPS >= _tuning.result_time or cat or boss:
				_finish_result()
		Screen.NAME:
			# Only a change of the button is a player. One held down (a bag on it, a
			# pad lying face down, a latched "press = hold") is not, so it cannot keep
			# the booth here; name_time_max ends even one that flickers.
			var held := cat_held if name_side == &"cat" else boss_held
			_idle_time = 0.0 if held != _name_held else _idle_time + delta
			_name_held = held
			if spin.tick(delta, held) or name_seconds_left() <= 0:
				_finish_name()
		Screen.BOARD:
			if cat or boss or screen_time + _EPS >= _tuning.board_time:
				to_attract()

## A press counts once the button has rested press_rest on this screen (and,
## on the result, once result_lock has passed).
func _press(side: StringName, held: bool, delta: float) -> bool:
	var edge: bool = held and not _was[side]
	_was[side] = held
	if held:
		if not _armed[side]:
			_rest[side] = 0.0
	else:
		_rest[side] += delta
		if not _armed[side] and _rest[side] + _EPS >= _tuning.press_rest:
			_armed[side] = screen != Screen.RESULT or screen_time + _EPS >= _tuning.result_lock
	return edge and _armed[side]


## Attract cycles title, demo, then the board, which is skipped when nothing
## was scored today or the board has its own window.
func attract_phase(today_start := 0) -> AttractPhase:
	var title := _tuning.attract_title_time
	var demo := _tuning.attract_demo_time
	var with_board := inline_board and (_cats.any_since(today_start) or _bosses.any_since(today_start))
	var cycle := title + demo + (_tuning.attract_board_time if with_board else 0.0)
	var t := fmod(screen_time + _EPS, maxf(cycle, _EPS))
	if t < title:
		return AttractPhase.TITLE
	if t < title + demo:
		return AttractPhase.DEMO
	return AttractPhase.BOARD


func result_takes_press() -> bool:
	return screen == Screen.RESULT and (_armed.cat or _armed.boss)


## Whole seconds before the name screen saves the letters shown by itself (no
## change of the button, or open for name_time_max); 0 elsewhere.
func name_seconds_left() -> int:
	if screen != Screen.NAME:
		return 0
	var left := minf(_tuning.screen_idle_limit - _idle_time, _tuning.name_time_max - screen_time)
	return maxi(ceili(left - _EPS), 0)


## own: the cat player's share of the score, -1 for all of it.
func run_finished(score: int, cause: StringName, minutes_left: int, today_start: int, own := -1, boss_own := true) -> void:
	last_score = score
	own_score = score if own < 0 else own
	own_firing = boss_own
	last_cause = cause
	last_minutes_left = minutes_left if cause == &"fired" else 0
	_today_start = today_start
	if cause == &"idle":
		to_attract()
	else:
		_show(Screen.RESULT)


## The side whose win goes on a board, or empty: a person who won, and a score
## good enough for today's board.
func signer() -> StringName:
	match last_cause:
		&"clocked_out":
			if human_cat and _cats.qualifies(own_score, CAT_ROWS, _today_start):
				return &"cat"
		&"fired":
			if human_boss and own_firing and _bosses.qualifies(last_minutes_left, 1, _today_start):
				return &"boss"
	return &""


## Treat both buttons as held until let go (a press used up elsewhere).
func swallow_press() -> void:
	_was = {cat = true, boss = true}
	if screen == Screen.NAME and name_side == &"cat": # the menu's keys are the cat's
		spin.swallow_press()


## Starts a day straight away with bots on both sides (demo and soak).
func start_play() -> void:
	human_cat = false
	human_boss = false
	_show(Screen.PLAY)


func to_attract() -> void:
	human_cat = false
	human_boss = false
	_show(Screen.ATTRACT)


func _finish_result() -> void:
	name_side = signer()
	_show(Screen.NAME if name_side != &"" else Screen.BOARD)


func _finish_name() -> void:
	var value := own_score if name_side == &"cat" else last_minutes_left
	name_confirmed.emit(name_side, name_text, value)
	_show(Screen.BOARD)


func _show(next: Screen) -> void:
	screen = next
	screen_time = 0.0
	_idle_time = 0.0
	_name_held = false
	_rest = {cat = 0.0, boss = 0.0}
	_armed = {cat = false, boss = false}
	if next == Screen.NAME:
		spin = NameSpin.new(_tuning)
	screen_changed.emit(screen)
