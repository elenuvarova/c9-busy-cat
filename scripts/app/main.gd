class_name Main
extends Node2D
## The booth: attract → join → one workday → timesheet → name → board →
## attract (BoothFlow). Reads the two buttons, steps the run, logs every run to
## user://sessions.csv and keeps two boards: the cats of the day by FUN and the
## boss of the day for the fastest firing. --demo lets two bots play forever;
## --seed=N fixes the bots' first seed; --grey draws grey shapes; --peek=board|name
## opens that screen with sample rows.

const TUNING_PATH := "res://data/tuning.tres"
const DEMO_SCORE_TIME := 3.0
const S = BoothFlow.Screen

var flow: BoothFlow
var run: Run
var demo := false
var session_path := "user://sessions.csv"
var cats_path := "user://cats.json"
var bosses_path := "user://bosses.json"
var cats: Scores
var bosses: Scores
var screen: BoothFlow.Screen:
	get:
		return flow.screen
var human_cat: bool:
	get:
		return flow.human_cat
var human_boss: bool:
	get:
		return flow.human_boss

## "Press to hold" for the boss's button, for players who cannot hold one
## (--toggle-boss, or the operator menu): a press holds, the next lets go.
var boss_toggle := HoldToggle.new()

var _tuning: Tuning
## The boss's button as read, before the toggle.
var _boss_raw := false
var _office: Office
var _overlay: Node2D
var _cat_bot: CatBot
## Drives both sides of the attract demo day (null outside it).
var _demo_script: DemoScript
var _boss_bot: BossBot
var _cause := &""
var _mark_name := ""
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
	boss_toggle.enabled = "--toggle-boss" in args
	SpriteBook.grey = "--grey" in args
	_seed = int(Time.get_unix_time_from_system())
	for a in args:
		if a.begins_with("--seed="):
			_seed = a.trim_prefix("--seed=").to_int()
		if a.begins_with("--cat=") and StringName(a.trim_prefix("--cat=")) in CatBot.SKILLS:
			_cat_skill = StringName(a.trim_prefix("--cat="))
		if a.begins_with("--boss=") and StringName(a.trim_prefix("--boss=")) in BossBot.SKILLS:
			_boss_skill = StringName(a.trim_prefix("--boss="))
	cats = Scores.new()
	cats.path = cats_path
	cats.load_table()
	bosses = Scores.new()
	bosses.path = bosses_path
	bosses.load_table()
	flow = BoothFlow.new(_tuning, cats.table, bosses.table)
	flow.screen_changed.connect(_on_screen)
	flow.name_confirmed.connect(_on_name)
	_overlay = Node2D.new()
	_overlay.z_index = 10
	_overlay.draw.connect(_draw_overlay)
	add_child(_overlay)
	if demo:
		flow.start_play()
	for a in args:
		if a.begins_with("--peek="):
			_peek(a.trim_prefix("--peek="))


## --peek=board|name: sample rows (in memory only, never saved) and that screen
## held open, for screenshots of screens the frame tool cannot reach by buttons.
func _peek(what: String) -> void:
	var now := int(Time.get_unix_time_from_system())
	for row in [["MIA", 2410], ["TOM", 1980], ["ZED", 1720]]:
		cats.table.submit(row[0], row[1], now)
	bosses.table.submit("REX", 380, now)
	_tuning.board_time = 1e6
	_tuning.screen_idle_limit = 1e6
	flow.last_cause = &"fired"
	flow.name_side = &"boss" if what == "name" else &"cat"
	flow.screen = S.NAME if what == "name" else S.BOARD
	_mark_name = "TOM"
	if what == "name":
		flow.spin = NameSpin.new(_tuning)
		flow.spin.tick(0.0, false)
		flow.spin.tick(_tuning.name_step * 3, true)
		flow.spin.tick(_tuning.name_lock + 0.1, false)
		flow.spin.tick(_tuning.name_step * 11, true)
		flow.spin.tick(_tuning.name_lock * 0.5, false)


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


## One frame of the booth with both buttons; tests call this directly.
func tick(dt: float, cat_held: bool, boss_held: bool) -> void:
	if demo:
		if screen == S.PLAY:
			_step_run(dt, false, false)
		elif flow.screen_time >= DEMO_SCORE_TIME:
			flow.start_play()
		else:
			flow.screen_time += dt
		_overlay.queue_redraw()
		return
	_boss_raw = boss_held
	var boss_down := boss_toggle.filter(boss_held)
	flow.tick(dt, cat_held, boss_down)
	if screen == S.PLAY and run != null:
		_step_run(dt, cat_held, boss_down)
	elif screen == S.ATTRACT:
		_tick_attract(dt)
	_overlay.queue_redraw()


## The demo day runs only while the attract shows it, fresh each time.
func _tick_attract(dt: float) -> void:
	var showing := flow.attract_phase(cats.today_start()) == BoothFlow.AttractPhase.DEMO
	if showing and _demo_script == null:
		_start(true)
	elif not showing and _demo_script != null:
		_clear_run()
	if _demo_script != null:
		var press := _demo_script.decide(run, dt)
		run.step(dt, press.x > 0.5, press.y > 0.5)


func _step_run(dt: float, cat_held: bool, boss_held: bool) -> void:
	_office.bot_cat = not human_cat
	_office.bot_boss = not human_boss
	var cat_down := cat_held if human_cat else _cat_bot.decide(run, dt)
	var boss_down := boss_held if human_boss else _boss_bot.decide(run, dt)
	run.step(dt, cat_down, boss_down)


func _on_screen(next: BoothFlow.Screen) -> void:
	# A latched hold never carries from one screen into the next.
	boss_toggle.reset(_boss_raw)
	match next:
		S.PLAY:
			_start()
		S.ATTRACT:
			_clear_run()
		S.NAME:
			_mark_name = ""


func _clear_run() -> void:
	if _office != null:
		_office.queue_free()
		_office = null
	run = null
	_demo_script = null
	_cat_bot = null
	_boss_bot = null


## A real day, or (attract_demo) the scripted demo day, which is never logged.
func _start(attract_demo := false) -> void:
	_clear_run()
	_seed += 1
	run = Run.new(_tuning)
	if attract_demo:
		_demo_script = DemoScript.new()
	else:
		run.finished.connect(_on_finished)
	_cat_bot = CatBot.new(_seed, _cat_skill)
	_boss_bot = BossBot.new(_seed, _boss_skill)
	_office = Office.new()
	add_child(_office)
	move_child(_office, 0)
	_office.setup(run, _seed)
	# The demo has its own strip; no "bot, press to play" tags over it.
	_office.bot_cat = not human_cat and not attract_demo
	_office.bot_boss = not human_boss and not attract_demo


func _on_finished(score: int, cause: StringName) -> void:
	_cause = cause
	SessionLog.append(session_path, SessionLog.format_row(int(Time.get_unix_time_from_system()), run, cause, mode()))
	if demo:
		flow.screen = S.RESULT
		flow.screen_time = 0.0
		return
	flow.run_finished(score, cause, minutes_left(run), cats.today_start())


## Office minutes left before 18:00 when the day ended.
static func minutes_left(day: Run) -> int:
	return roundi((1.0 - clampf(day.elapsed / day.tuning.day_length, 0.0, 1.0)) * DayStats.DAY_MINUTES)


func _on_name(side: StringName, name: String, value: int) -> void:
	_mark_name = ScoreTable.clean_name(name)
	(cats if side == &"cat" else bosses).submit(name, value)


## Who plays this day, for the log and the timesheet.
func mode() -> StringName:
	if demo:
		return &"demo"
	if human_cat and human_boss:
		return &"duel"
	return &"cat_vs_bot" if human_cat else &"boss_vs_bot"


func _draw_overlay() -> void:
	match screen:
		S.ATTRACT:
			match flow.attract_phase(cats.today_start()):
				BoothFlow.AttractPhase.BOARD:
					DayBoard.paint(_overlay, cats.table, bosses.table, cats.today_start())
				BoothFlow.AttractPhase.DEMO:
					_draw_demo()
				_:
					_draw_title()
		S.JOIN:
			_draw_title()
		S.RESULT:
			if run != null:
				ResultTimesheet.paint(_overlay, run, _cause, flow.result_takes_press(), mode())
		S.NAME:
			_draw_name()
		S.BOARD:
			DayBoard.paint(_overlay, cats.table, bosses.table, cats.today_start(), _mark_name)


## The two sides, each above its own button: press yours to play it.
func _draw_title() -> void:
	# The office itself, dimmed, with each player's character over their button.
	if SpriteBook.draw_prop(_overlay, &"room", Vector2.ZERO, Color(0.55, 0.55, 0.6)):
		SpriteBook.draw(_overlay, &"boss_look", Vector2(34, 184), 0.0)
		SpriteBook.draw(_overlay, &"cat_party", Vector2(282, 180), flow.screen_time)
	else:
		_overlay.draw_rect(Rect2(0, 0, 320, 180), Style.WALL)
		_overlay.draw_rect(Rect2(160, 0, 160, 180), Style.FLOOR)
	SpriteBook.draw_frame(_overlay, &"note", Rect2(88, 6, 144, 36))
	Style.title(_overlay, Vector2(0, 25), "BUSY CAT", 16, Style.INK, HORIZONTAL_ALIGNMENT_CENTER, 320)
	Style.text(_overlay, Vector2(0, 37), "a duel at the office", Style.CALM, HORIZONTAL_ALIGNMENT_CENTER, 320)
	var blink := int(flow.screen_time * 2.0) % 2 == 0
	_draw_side(Vector2(58, 56), "< BOSS", "HOLD = look", "catch it 3 times", human_boss, blink)
	_draw_side(Vector2(162, 56), "CAT >", "TAP = party", "stop if he looks", human_cat, blink)
	if screen == S.JOIN:
		var left := maxf(_tuning.join_wait - flow.screen_time, 0.0)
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
	if screen == S.JOIN:
		var tag := "READY" if joined else ("press to join" if blink else "")
		Style.text(_overlay, at + Vector2(0, 58), tag, Style.ACCENT if joined else Style.DANGER, HORIZONTAL_ALIGNMENT_CENTER, W)


## The winner signs today's board: hold to spin a letter, let go to set it.
func _draw_name() -> void:
	if not SpriteBook.draw_prop(_overlay, &"room", Vector2.ZERO, Color(0.45, 0.45, 0.5)):
		_overlay.draw_rect(Rect2(0, 0, 320, 180), Style.WALL)
	var cat := flow.name_side == &"cat"
	SpriteBook.draw(_overlay, &"cat_party" if cat else &"boss_look", Vector2(282, 180) if cat else Vector2(34, 184), flow.screen_time)
	SpriteBook.draw_frame(_overlay, &"note", Rect2(70, 30, 180, 112))
	Style.title(_overlay, Vector2(0, 50), "%s OF THE DAY" % ("CAT" if cat else "BOSS"), 8, Style.INK, HORIZONTAL_ALIGNMENT_CENTER, 320)
	Style.text(_overlay, Vector2(0, 62), "sign the board", Style.CALM, HORIZONTAL_ALIGNMENT_CENTER, 320)
	var spin := flow.spin
	var name := flow.name_text
	for i in NameSpin.SLOTS:
		var x := 124 + i * 26
		var current := i == spin.slot
		Style.title(_overlay, Vector2(x, 96), name[i], 16, Style.ACCENT if current else Style.INK, HORIZONTAL_ALIGNMENT_CENTER, 20)
		if current:
			_overlay.draw_rect(Rect2(x + 2, 100, 16, 2), Style.ACCENT)
			var p := spin.lock_progress()
			if p > 0.0:
				_overlay.draw_rect(Rect2(x + 2, 104, 16 * p, 2), Style.CALM)
	Style.text(_overlay, Vector2(0, 122), "HOLD = spin the letter", Style.INK, HORIZONTAL_ALIGNMENT_CENTER, 320)
	Style.text(_overlay, Vector2(0, 134), "let go = set  (%d)" % flow.name_seconds_left(), Style.CALM, HORIZONTAL_ALIGNMENT_CENTER, 320)


## Over the demo day: what is happening, and how to join.
func _draw_demo() -> void:
	if run == null:
		return
	var blink := int(flow.screen_time * 2.0) % 2 == 0
	SpriteBook.draw_frame(_overlay, &"note", Rect2(96, 2, 128, 14))
	Style.text(_overlay, Vector2(0, 12), "DEMO - press to play" if blink else "DEMO", Style.DANGER, HORIZONTAL_ALIGNMENT_CENTER, 320)
	var line := DemoScript.caption(run.boss.phase, run.pot.mult())
	var w := Style.small().get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 14
	SpriteBook.draw_frame(_overlay, &"stamp" if run.boss.phase == BossMove.Phase.LOOK else &"note", Rect2(160 - w / 2, 158, w, 16))
	Style.text(_overlay, Vector2(0, 169), line, Style.INK, HORIZONTAL_ALIGNMENT_CENTER, 320)
