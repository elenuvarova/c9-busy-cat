class_name Monkey
extends Node
## Monkey test: two MonkeyBot hands play booth cycles through the real Main,
## open the operator menu at any moment and change settings, while every step
## is held against rules that must never break. Seeded, so a failure replays:
## tools/soak.sh --monkey [seeds] [cycles], or one seed with
## godot --headless --path . res://scenes/dev/monkey.tscn -- --seed=N --cycles=M

const S := BoothFlow.Screen
const P := BossMove.Phase
const DT := 1.0 / 60.0
const EPS := 0.001
## Steps between "beat" lines; tools/soak.sh reads their silence as a freeze.
const BEAT := 6000
## Which screens may follow which.
const NEXT := {
	S.ATTRACT: [S.JOIN, S.PLAY],
	S.JOIN: [S.PLAY],
	S.PLAY: [S.RESULT, S.ATTRACT],
	S.RESULT: [S.NAME, S.BOARD],
	S.NAME: [S.BOARD],
	S.BOARD: [S.ATTRACT],
}
## What the boss may do next.
const MOVES := {
	P.AWAY: [P.HINT, P.LECTURE],
	P.HINT: [P.TURN, P.FAKE, P.AWAY, P.LECTURE],
	P.TURN: [P.LOOK, P.RETURN],
	P.LOOK: [P.RETURN, P.LECTURE],
	P.RETURN: [P.AWAY],
	P.FAKE: [P.AWAY],
	P.LECTURE: [P.AWAY],
}

signal finished

var seed_value := 1
var cycles := 50
var quit_when_done := true
var file_prefix := ""

var main: Main
var cat_hand: MonkeyBot
var boss_hand: MonkeyBot
var steps := 0
var cycles_done := 0
var problem := ""
## What the run covered, for the report.
var seen := {menus = 0, hitches = 0, idle = 0, names = 0, fired = 0, won = 0, quota_missed = 0, looks = 0, fakes = 0}

var _screen := S.ATTRACT
## Seconds on this screen, menu time left out; the day counts clamped steps.
var _on_screen := 0.0
var _frame_dt := DT
var _in_menu := 0.0
var _run: Run
var _score := 0
var _strikes := 0
var _cups := 0
var _elapsed := 0.0
var _phase := P.AWAY
var _phase_time := 0.0
var _since_fake := INF
var _since_look := INF
var _mix := RandomNumberGenerator.new()


func _ready() -> void:
	if get_tree().current_scene == self:
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--seed="):
				seed_value = int(a.get_slice("=", 1))
			elif a.begins_with("--cycles="):
				cycles = maxi(int(a.get_slice("=", 1)), 1)
	if file_prefix == "":
		file_prefix = "user://monkey_%d" % seed_value
	process_mode = Node.PROCESS_MODE_ALWAYS # the operator menu pauses the tree
	_mix.seed = seed_value
	cat_hand = MonkeyBot.new(seed_value, true)
	boss_hand = MonkeyBot.new(seed_value, false)
	_remove_files()
	main = load("res://scenes/main.tscn").instantiate() as Main
	main.cats_path = file_prefix + "_cats.json"
	main.bosses_path = file_prefix + "_bosses.json"
	main.session_path = file_prefix + "_sessions.csv"
	main.booth_path = file_prefix + "_booth.cfg"
	add_child(main)
	main.set("_seed", seed_value)
	main.set_process(false)
	main.flow.screen_changed.connect(_on_screen_changed)
	main.flow.name_confirmed.connect(func(_side: StringName, _n: String, _v: int) -> void: seen.names += 1)
	print("START monkey seed=%d cycles=%d" % [seed_value, cycles])


func _process(_delta: float) -> void:
	if main == null:
		return
	# A few seconds of play, then one engine frame, so freed nodes go and
	# every screen is drawn at all sorts of moments.
	for i in _mix.randi_range(20, 400):
		_step()
		if problem != "" or cycles_done >= cycles:
			_finish()
			return


func _step() -> void:
	steps += 1
	if steps % BEAT == 0:
		print("beat seed=%d step=%d cycle=%d screen=%s" % [seed_value, steps, cycles_done, S.keys()[main.screen]])
	# Now and then the computer hitches, or wakes from sleep minutes later.
	_frame_dt = DT
	if _mix.randf() < 0.0002:
		_frame_dt = [0.1, 0.5, 3.0, 600.0][_mix.randi_range(0, 3)]
		seen.hitches += 1
	if _operator():
		# The step that closes the menu still belongs to it.
		_check(get_tree().paused == main.is_operator_menu_open(), "the menu and the pause disagree")
		_in_menu += _frame_dt
		_check(_in_menu <= Main.OPERATOR_IDLE_MAX + _frame_dt + 1.0, "the menu stayed open %.0f s" % _in_menu)
		return
	_in_menu = 0.0
	_check(not get_tree().paused, "the game is paused with no menu open")
	var before := _screen
	var run := main.run if main.screen == S.PLAY else null
	main.tick(_frame_dt, cat_hand.decide(run, _frame_dt), boss_hand.decide(run, _frame_dt))
	if _screen == before:
		_on_screen += minf(_frame_dt, main.run.tuning.max_step) if _screen == S.PLAY and main.run != null else _frame_dt
	_check_run()
	_check_screen_time()


## The operator's keys: opened at random, poked at, sometimes just left open.
func _operator() -> bool:
	var esc := false
	var arrows := Vector2.ZERO
	var select := false
	if main.is_operator_menu_open():
		if _mix.randf() < 0.1:
			arrows = [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT][_mix.randi_range(0, 3)]
		select = _mix.randf() < 0.01
		if select:
			_in_menu = -_frame_dt # it closes so long after the last press, also over a hitch
		esc = _mix.randf() < 0.002
	elif _mix.randf() < 0.0003:
		main.open_operator_menu()
		seen.menus += 1
	return main.operator_input(_frame_dt, esc, arrows, select)


func _on_screen_changed(next: BoothFlow.Screen) -> void:
	_check(next in NEXT[_screen], "screen %s went to %s" % [S.keys()[_screen], S.keys()[next]])
	if _screen == S.PLAY and next == S.ATTRACT:
		seen.idle += 1
	if next == S.RESULT:
		match main.flow.last_cause:
			&"fired": seen.fired += 1
			&"clocked_out": seen.won += 1
			&"under_quota": seen.quota_missed += 1
	_screen = next
	_on_screen = 0.0
	if next == S.ATTRACT:
		cycles_done += 1
		_check_boards()


func _check_run() -> void:
	var run := main.run
	if run == null:
		_run = null
		return
	var t := run.tuning
	if run != _run:
		_run = run
		_score = 0
		_strikes = 0
		_cups = t.cups
		_elapsed = 0.0
		_phase = run.boss.phase # the day's first step is already played
		_phase_time = 0.0
		_since_fake = INF
		_since_look = INF
		run.boss.phase_changed.connect(_on_phase)
	var d := minf(_frame_dt, t.max_step)
	# He stands still once the day has ended, and behind the join screen.
	if not run.is_over and main.screen != S.JOIN:
		_phase_time += d
		_since_fake += d
		_since_look += d
	_check(run.score >= _score, "score fell from %d to %d" % [_score, run.score])
	_check(run.strikes >= _strikes and run.strikes <= t.strikes_to_fire and run.strikes - _strikes <= 1, "warnings went from %d to %d" % [_strikes, run.strikes])
	_check(run.boss.cups_left >= 0 and run.boss.cups_left <= _cups and _cups - run.boss.cups_left <= 1, "cups went from %d to %d" % [_cups, run.boss.cups_left])
	_check(run.pot.pot >= 0.0 and run.pot.pot < 100000.0, "pot at %.1f" % run.pot.pot)
	_check(run.elapsed <= t.day_length + EPS, "the clock is at %.2f of %.0f s" % [run.elapsed, t.day_length])
	_check(run.elapsed >= _elapsed - EPS or run.elapsed == t.day_length, "the clock went back from %.2f to %.2f" % [_elapsed, run.elapsed])
	_check(run.strikes < t.strikes_to_fire or run.is_over, "three warnings and still at work")
	_check(not run.boss.sees() or run.boss.phase == P.LOOK, "he sees with his back turned")
	_check(_phase != P.LOOK or _phase_time <= t.look_max + t.max_step * 2, "a look of %.2f s" % _phase_time)
	_score = run.score
	_strikes = run.strikes
	_cups = run.boss.cups_left
	_elapsed = run.elapsed


## Called from inside the boss's step, before this frame's time is added above.
func _on_phase(next: BossMove.Phase) -> void:
	var t := _run.tuning
	var d := minf(_frame_dt, t.max_step)
	var lasted := _phase_time + d
	_check(next in MOVES[_phase], "the boss went from %s to %s" % [P.keys()[_phase], P.keys()[next]])
	if next == P.LOOK:
		seen.looks += 1
		_check(lasted + EPS >= t.turn_time, "a look after a turn of only %.2f s" % lasted)
	if next == P.FAKE:
		seen.fakes += 1
		_check(_since_fake + d + EPS >= t.fake_cooldown, "two fakes %.2f s apart" % (_since_fake + d))
		_since_fake = -d
	if next == P.HINT:
		_check(_since_look + d + EPS >= t.look_cooldown, "a new move %.2f s after turning back" % (_since_look + d))
	if _phase == P.RETURN:
		_since_look = -d
	_phase = next
	_phase_time = -d


func _check_screen_time() -> void:
	var t := main.tuning_now()
	var longest := {
		S.JOIN: t.join_wait,
		# The longest day the operator can set, a lecture at the bell, the walk out.
		S.PLAY: BoothConfig.DAY_LENGTHS.max() + t.catch_freeze + t.lecture_time + Office.EXIT_TIME,
		S.RESULT: t.result_time,
		S.NAME: t.name_time_max,
		S.BOARD: t.board_time,
	}
	if longest.has(_screen):
		_check(_on_screen <= longest[_screen] + _frame_dt + 0.1, "%s stayed up %.1f s" % [S.keys()[_screen], _on_screen])


func _check_boards() -> void:
	for board: Scores in [main.cats, main.bosses]:
		var rows := board.table.top(1000)
		_check(rows.size() <= ScoreTable.MAX_ENTRIES, "%d scores kept" % rows.size())
		for i in rows.size():
			var who := String(rows[i]["name"])
			_check(who.length() == 3 and who == ScoreTable.clean_name(who) and int(rows[i]["score"]) > 0, "bad row %s" % rows[i])
			_check(i == 0 or int(rows[i - 1]["score"]) >= int(rows[i]["score"]), "a board is out of order at %d" % i)


func _check(ok: bool, what: String) -> void:
	if not ok and problem == "":
		problem = what


func _finish() -> void:
	var line := "seed=%d cycles=%d steps=%d" % [seed_value, cycles_done, steps]
	for key: String in seen:
		line += " %s=%d" % [key, seen[key]]
	print("RESULT clean %s" % line if problem == "" else "RESULT broken %s: %s" % [line, problem])
	main.close_operator_menu()
	main.queue_free()
	main = null
	_remove_files()
	finished.emit()
	if quit_when_done:
		await get_tree().process_frame
		get_tree().quit(0 if problem == "" else 1)


func _remove_files() -> void:
	for file in ["_cats.json", "_bosses.json", "_sessions.csv", "_booth.cfg"]:
		for ending in ["", ".tmp", ".bak"]:
			DirAccess.remove_absolute(ProjectSettings.globalize_path(file_prefix + file + ending))
