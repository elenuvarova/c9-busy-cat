class_name Main
extends Node2D
## The booth: attract → join → one workday → timesheet → name → board →
## attract (BoothFlow). Reads the two buttons, steps the run, logs every run to
## user://sessions.csv and keeps two boards: the cats of the day by FUN and the
## boss of the day for the fastest firing. --demo lets two bots play forever;
## --board-window opens the second-monitor board on one screen; --seed=N fixes the bots' first seed; hold Esc 2 s for the operator menu; --grey draws grey shapes; --peek=board|name|menu|call|fired
## opens that screen (boards with sample rows).

const TUNING_PATH := "res://data/tuning.tres"
const DEMO_SCORE_TIME := 3.0
## "DEMO – press to play" ("tap" on a touch screen): under the HUD strip, so the cups and the quota bar stay in view.
const DEMO_STRIP := Rect2(96, Hud.HEIGHT + 2, 128, 14)
## One side's card on the title.
const CARD := Vector2(100, 78)
## Seconds Esc must be held to open the operator menu.
const OPERATOR_HOLD := 2.0
## Seconds without a change of input before a forgotten operator menu closes
## (it pauses the game, and nobody may be there to notice), and the longest it
## stays open without a press of the select key, whatever a faulty key does.
const OPERATOR_IDLE := 60.0
const OPERATOR_IDLE_MAX := 180.0
## Cmd+Q, Alt+F4 or the window's button asks first; again within QUIT_WINDOW msec quits.
## "Again" means the keys were let go in between: a held key repeats, and how late that
## starts is the system's setting. Requests closer than QUIT_FRESH are one key too,
## should the system keep the keys to itself. No key repeat starts later than
## QUIT_SURELY, so then it is another press even if a key seems stuck.
const QUIT_WINDOW := 5000
const QUIT_FRESH := 600
const QUIT_SURELY := 2500
const QUIT_KEYS: Array[Key] = [KEY_Q, KEY_F4, KEY_META, KEY_ALT]
## Of these, the ones tapped while Cmd or Alt may stay down: coming up is a let-go by itself.
const QUIT_TAPPED: Array[Key] = [KEY_Q, KEY_F4]
## A frame longer than this (s) can hide a finger that came up and went down again. In a shorter
## one that is a button that bounces.
const SLOW_FRAME := 0.04
const S = BoothFlow.Screen

var flow: BoothFlow
var run: Run
var demo := false
var session_path := "user://sessions.csv"
var cats_path := "user://cats.json"
var bosses_path := "user://bosses.json"
var booth_path := BoothConfig.PATH
var booth: BoothConfig
## Today's boards on a second monitor, when there is one.
var board: Booth
var cats: Scores
## Effects and the party music; the attract demo stays silent.
var sound: Sound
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
## --toggle-boss (in the browser ?hold); tests set it before the scene is added, like demo.
var toggle_flag := false
var _menu: OperatorMenu
var _menu_view: OperatorMenuView
var _esc_held := 0.0
var _esc_was := false
var _menu_idle := 0.0
var _menu_unpressed := 0.0
var _menu_input := []
## The last save of the operator's settings failed; the menu says so.
var _booth_unsaved := false
## The arrows as last read, so one held while the menu opens is not a choice.
var _arrows := Vector2.ZERO
var _office: Office
var _overlay: Node2D
var _cat_bot: CatBot
## Drives both sides of the attract demo day (null outside it).
var _demo_script: DemoScript
var _boss_bot: BossBot
var _cause := &""
## Seconds of the fired cat walking out before the timesheet shows; 0 when none.
var _exit_left := 0.0
var _exit_score := 0
var _mark_name := ""
## Its place on today's cat board, to light that row; 0 none.
var _mark_place := 0
## Mouse and touch points held down, by id: [on the boss's (left) half, since when (msec)].
var _points := {}
## A side pressed since the last frame, even if already let go: a quick tap on
## a phone can go down and up between two frames, and must still count.
var _tapped := {true: false, false: false}
## The same, with no other finger on that side as it was pressed.
var _pressed_anew := {true: false, false: false}
## The pads changed since the last frame: held keys were pressed again, by us.
var _rebound := false
var _seed := 0
## Bot levels; --cat=novice|calm|expert and --boss=weak|average|strong set them
## (handy for checking a moment, such as the ×5 party, in the demo).
var _cues: SoundCues
var _cat_skill := &"calm"
var _boss_skill := &"average"
## --qa (web only): the state below goes to window.__busycat every frame, so
## tools/web_play.cjs can check what the browser build is doing.
var _qa := false
var _qa_file: FileAccess
var _qa_wait := 0.0
## --no-shake: the web page asks for this when the viewer prefers reduced motion.
var _no_shake := false
## What the title's cards tell people to press: letters in a browser, the place to tap on a
## touch screen, else the booth's buttons or gamepads.
var web := OS.has_feature("web")
var touch := DisplayServer.is_touchscreen_available()
## When the game was last asked to close (msec), or -1 when nothing is asked.
var _close_at := -1
## Since that request a frame with none of the quit keys down has gone by, or Q or F4 came up.
var _quit_let_go := false
var _quit_note: Node2D


func _ready() -> void:
	Controls.ensure()
	Input.joy_connection_changed.connect(_on_pads_changed)
	# A copy: the operator menu changes the workday without touching the
	# shared resource the tests and bots load.
	_tuning = (load(TUNING_PATH) as Tuning).duplicate()
	# Main runs while the tree is paused for the operator menu; the office does not.
	process_mode = Node.PROCESS_MODE_ALWAYS
	var args := OS.get_cmdline_args() + OS.get_cmdline_user_args()
	demo = demo or "--demo" in args
	toggle_flag = toggle_flag or "--toggle-boss" in args
	_qa = "--qa" in args
	_no_shake = "--no-shake" in args
	SpriteBook.grey = "--grey" in args
	_seed = int(Time.get_unix_time_from_system())
	for a in args:
		if a.begins_with("--seed="):
			_seed = a.trim_prefix("--seed=").to_int()
		if a.begins_with("--cat=") and StringName(a.trim_prefix("--cat=")) in CatBot.SKILLS:
			_cat_skill = StringName(a.trim_prefix("--cat="))
		if a.begins_with("--boss=") and StringName(a.trim_prefix("--boss=")) in BossBot.SKILLS:
			_boss_skill = StringName(a.trim_prefix("--boss="))
	if not OS.has_feature("web"):
		Input.mouse_mode = Input.MOUSE_MODE_HIDDEN # no arrow over a full-screen booth
	sound = Sound.new()
	sound.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(sound)
	booth = BoothConfig.load_from(booth_path)
	booth.hold_asked = toggle_flag
	_apply_booth()
	cats = Scores.new()
	cats.path = cats_path
	cats.load_table()
	bosses = Scores.new()
	bosses.path = bosses_path
	bosses.load_table()
	flow = BoothFlow.new(_tuning, cats.table, bosses.table)
	flow.screen_changed.connect(_on_screen)
	flow.name_confirmed.connect(_on_name)
	board = Booth.new()
	board.flow = flow
	board.cats = cats
	board.bosses = bosses
	board.force_window = "--board-window" in args
	# Only exported desktop builds (or --board-window) open a window, so work in
	# the editor, the tests and the soak never puts one on screen.
	board.window_allowed = (OS.has_feature("template") or board.force_window) \
		and not OS.has_feature("web") and DisplayServer.get_name() != "headless"
	board.screens_changed.connect(_apply_window)
	add_child(board)
	_overlay = Node2D.new()
	_overlay.z_index = 10
	_overlay.draw.connect(_draw_overlay)
	add_child(_overlay)
	# An exported game asks before it closes: Q is beside the boss's A, and a booth that a
	# child has closed stands dark until somebody notices.
	if OS.has_feature("template") and not OS.has_feature("web"):
		get_tree().auto_accept_quit = false
	_quit_note = Node2D.new()
	_quit_note.z_index = 30 # over the operator menu too
	_quit_note.visible = false
	_quit_note.draw.connect(_draw_quit_note)
	add_child(_quit_note)
	if demo:
		flow.start_play()
	for a in args:
		if a.begins_with("--peek="):
			_peek(a.trim_prefix("--peek="))


## --peek=menu opens the operator menu (quit: with the question over it).
## --peek=board|name: sample rows (in memory only, never saved) and that screen
## held open, for screenshots of screens the frame tool cannot reach by buttons.
func _peek(what: String) -> void:
	if what == "menu" or what == "quit":
		open_operator_menu()
		if what == "quit":
			close_asked()
		return
	# A day already on: the cat on the phone at 14:00, or just fired and walking out.
	if what == "call" or what == "fired":
		flow.start_play()
		flow.human_cat = true
		run.elapsed = run.tuning.day_length * 5.0 / 9.0
		_office.work_pose = "on the phone, nodding"
		if what == "fired":
			run.strikes = run.tuning.strikes_to_fire
			_office.stamp_text = Gags.warning(run.strikes)
			run._finish(&"fired")
		return
	var now := int(Time.get_unix_time_from_system())
	for row in [["MIA", 2410], ["TOM", 1980], ["ZED", 1720]]:
		cats.table.submit(row[0], row[1], now)
	bosses.table.submit("REX", 380, now)
	_tuning.board_time = 1e6
	# The name screen keeps its real countdown, so a screenshot shows a real number.
	if what != "name":
		_tuning.screen_idle_limit = 1e6
	flow.last_cause = &"fired"
	flow.name_side = &"boss" if what == "name" else &"cat"
	flow.screen = S.NAME if what == "name" else S.BOARD
	_mark_name = "TOM"
	_mark_place = 2
	if what == "name":
		flow.spin = NameSpin.new(_tuning)
		flow.spin.tick(0.0, false)
		flow.spin.tick(_tuning.name_step * 3, true)
		flow.spin.tick(_tuning.name_lock + 0.1, false)
		flow.spin.tick(_tuning.name_step * 11, true)
		flow.spin.tick(_tuning.name_lock * 0.5, false)


func _process(delta: float) -> void:
	if _quit_note.visible and Time.get_ticks_msec() - _close_at > QUIT_WINDOW:
		_quit_note.visible = false
		_close_at = -1
	if not QUIT_KEYS.any(Input.is_key_pressed):
		_quit_let_go = true
	var arrows := Vector2(
		float(Input.is_physical_key_pressed(KEY_RIGHT)) - float(Input.is_physical_key_pressed(KEY_LEFT)),
		float(Input.is_physical_key_pressed(KEY_DOWN)) - float(Input.is_physical_key_pressed(KEY_UP)))
	var select := Input.is_physical_key_pressed(KEY_ENTER) or Input.is_physical_key_pressed(KEY_SPACE)
	# Both asked every frame, before the "or", so a stuck button is noticed.
	var cat_keys := Controls.held(&"cat")
	var boss_keys := Controls.held(&"boss")
	var cat_held := _point_held(false) or cat_keys
	var boss_held := _point_held(true) or boss_keys
	if not operator_input(delta, Input.is_physical_key_pressed(KEY_ESCAPE), arrows, select):
		if delta > SLOW_FRAME and not _rebound:
			_show_let_go(cat_held, boss_held, cat_keys, boss_keys)
		tick(delta, cat_held, boss_held)
	_forget_taps()
	_rebound = false
	if _qa:
		var state := qa_state()
		state.cat_held = cat_held
		state.boss_held = boss_held
		_report_qa(delta, state)


## People drum faster than a slow computer draws: a button let go and pressed again between two
## frames is down in both. A tick that takes no time shows the game that it was up.
func _show_let_go(cat_held: bool, boss_held: bool, cat_keys: bool, boss_keys: bool) -> void:
	var cat_anew := _is_anew(false, &"cat", cat_keys)
	var boss_anew := _is_anew(true, &"boss", boss_keys)
	if cat_anew or boss_anew:
		tick(0.0, cat_held and not cat_anew, boss_held and not boss_anew)


## Whether one side's button was pressed since the last frame with nothing else holding it
## through: a key or pad button and a finger on one side are one button. `keys`: a key or pad
## button holds it now.
func _is_anew(boss_side: bool, action: StringName, keys: bool) -> bool:
	var key_anew := Input.is_action_just_pressed(action)
	if keys and not key_anew:
		return false
	if _finger_on(boss_side) and not _pressed_anew[boss_side]:
		return false
	return key_anew or _pressed_anew[boss_side]


func _forget_taps() -> void:
	for boss_side in [true, false]:
		_tapped[boss_side] = false
		_pressed_anew[boss_side] = false


## --qa: in the browser the state is on window.__busycat every frame; a desktop
## build adds a line to user://qa.jsonl ten times a second (tools/hands/check.py).
func _report_qa(delta: float, state: Dictionary) -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.__busycat=" + JSON.stringify(state) + ";", true)
		return
	_qa_wait -= delta
	if _qa_wait > 0.0:
		return
	_qa_wait = 0.1
	if _qa_file == null:
		_qa_file = FileAccess.open("user://qa.jsonl", FileAccess.WRITE)
	if _qa_file != null:
		state.merge(_qa_windows())
		_qa_file.store_line(JSON.stringify(state))
		_qa_file.flush()


## Where the windows are.
func _qa_windows() -> Dictionary:
	var rect := func(at: Vector2i, size: Vector2i) -> Array: return [at.x, at.y, size.x, size.y]
	var screens := []
	for i in DisplayServer.get_screen_count():
		screens.append(rect.call(DisplayServer.screen_get_position(i), DisplayServer.screen_get_size(i)))
	return {
		screens = screens, window = rect.call(DisplayServer.window_get_position(), DisplayServer.window_get_size()),
		window_screen = DisplayServer.window_get_current_screen(), window_mode = DisplayServer.window_get_mode(),
		focused = DisplayServer.window_is_focused(), live = board.live_score,
		board = rect.call(board.window.position, board.window.size) if is_instance_valid(board.window) else [],
		board_screen = board.window_screen_source.call() if is_instance_valid(board.window) else -1,
	}


## The live balance numbers with the operator's settings applied.
func tuning_now() -> Tuning:
	return _tuning


## What the booth is doing, for checks from outside (tests, --qa in the browser).
func qa_state() -> Dictionary:
	var s := {
		screen = String(S.keys()[screen]).to_lower(),
		attract = String(BoothFlow.AttractPhase.keys()[flow.attract_phase(cats.today_start())]).to_lower(),
		human_cat = human_cat, human_boss = human_boss, mode = String(mode()),
		quit_asked = _quit_note.visible, menu = _menu != null, cause = String(_cause), name_side = String(flow.name_side),
		toggle = boss_toggle.enabled, day_length = _tuning.day_length,
		cats = cats.table.top(99, cats.today_start()).size(), bosses = bosses.table.top(99, cats.today_start()).size(),
		screen_time = snappedf(flow.screen_time, 0.01), takes_press = flow.result_takes_press(),
		name = flow.name_text if screen == S.NAME else _mark_name, slot = flow.spin.slot if screen == S.NAME else -1,
		name_left = flow.name_seconds_left(), last_score = flow.last_score, minutes_left = flow.last_minutes_left,
		menu_item = _menu.selected if _menu != null else -1, reset_armed = _menu != null and _menu.reset_armed,
		volume = booth.volume, music = booth.music, shake = booth.shake, music_on = sound.music_playing(),
		sfx = sound.played.slice(-6), pads = Input.get_connected_joypads().size(),
		objects = int(Performance.get_monitor(Performance.OBJECT_COUNT)), nodes = int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
		fps = int(Performance.get_monitor(Performance.TIME_FPS)),
	}
	if run != null:
		s.merge({score = run.score, pot = int(run.pot.pot), mult = run.pot.mult(), strikes = run.strikes,
			elapsed = snappedf(run.elapsed, 0.01), clock = run.clock_text(), over = run.is_over,
			boss = String(BossMove.Phase.keys()[run.boss.phase]).to_lower(), cups = run.boss.cups_left,
			fakes = run.boss.fakes, looks = run.boss.looks, sees = run.boss.sees(), taps = run.stats.taps,
			quota = run.tuning.quota, day = run.tuning.day_length, winner = String(run.winner)})
	return s


func _input(event: InputEvent) -> void:
	var half := get_viewport().get_visible_rect().size.x / 2.0
	if event is InputEventScreenTouch:
		if event.pressed:
			_press_point(event.index, event.position.x < half)
		else:
			_points.erase(event.index)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_press_point(-1, event.position.x < half)
		else:
			_points.erase(-1)
	elif event is InputEventKey and not event.pressed and event.keycode in QUIT_TAPPED:
		_quit_let_go = true


func _press_point(id: int, boss_side: bool) -> void:
	_pressed_anew[boss_side] = _pressed_anew[boss_side] or not _finger_on(boss_side)
	_points[id] = [boss_side, Time.get_ticks_msec()]
	_tapped[boss_side] = true


## Another app or tab took the focus: the key-up or finger-up that follows
## never reaches us, so let go of the keys and touches now rather than leave a
## side stuck down (the browser build does not do this by itself).
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and close_asked() and not get_tree().auto_accept_quit:
		get_tree().quit()
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_points.clear()
		_forget_taps()
		Controls.release_keys()


## The game is asked to close. True when it should: asked before, a moment ago, by another press.
func close_asked(now := Time.get_ticks_msec()) -> bool:
	var since := now - _close_at
	var again := _close_at >= 0 and since >= (QUIT_FRESH if _quit_let_go else QUIT_SURELY) and since <= QUIT_WINDOW
	_close_at = now
	_quit_let_go = false
	_quit_note.visible = true
	return again


func _draw_quit_note() -> void:
	SpriteBook.draw_frame(_quit_note, &"note", Rect2(72, 76, 176, 30))
	Style.title(_quit_note, Vector2(0, 88), "QUIT?", 8, Style.DANGER, HORIZONTAL_ALIGNMENT_CENTER, 320)
	Style.text(_quit_note, Vector2(0, 100), "do it again to close the game", Style.INK, HORIZONTAL_ALIGNMENT_CENTER, 320)


## A method, not a lambda: Input outlives this scene, a lambda would stay connected.
func _on_pads_changed(_pad: int, _connected: bool) -> void:
	Controls.ensure()
	_rebound = true


## Whether a finger or the mouse holds this half, or tapped it since the last frame.
func _point_held(boss_side: bool, now := Time.get_ticks_msec()) -> bool:
	return _tapped[boss_side] or _finger_on(boss_side, now)


## One that has not moved off for STUCK_MSEC (a palm, a bag on a tablet) is no player, like a
## stuck key.
func _finger_on(boss_side: bool, now := Time.get_ticks_msec()) -> bool:
	for id in _points:
		if _points[id][0] == boss_side and now - int(_points[id][1]) < Controls.STUCK_MSEC:
			return true
	return false


## Hold Esc for two seconds to open the operator menu; while it is open the
## game is paused and the arrows, Enter or Space and Esc go to the menu.
## Returns true while open.
func operator_input(dt: float, esc: bool, arrows: Vector2, select: bool) -> bool:
	var esc_pressed := esc and not _esc_was
	_esc_was = esc
	_esc_held = _esc_held + dt if esc else 0.0
	_arrows = arrows
	if _menu == null:
		if _esc_held >= OPERATOR_HOLD:
			open_operator_menu()
			_esc_held = -INF # do not reopen until Esc is released
		return _menu != null
	var now := [arrows, select, esc]
	_menu_idle = _menu_idle + dt if now == _menu_input else 0.0
	_menu_input = now
	_menu_unpressed = 0.0 if select else _menu_unpressed + dt
	if _menu_idle > OPERATOR_IDLE or _menu_unpressed > OPERATOR_IDLE_MAX:
		close_operator_menu()
		return true
	match _menu.tick(arrows, select):
		&"changed":
			_apply_booth()
			_save_booth()
		&"reset":
			cats.reset()
			bosses.reset()
			board.redraw()
			_tell_unsaved()
		&"close":
			close_operator_menu()
	if esc_pressed and _menu != null:
		close_operator_menu()
		_esc_held = -INF # still held: do not open it again
	if is_instance_valid(_menu_view):
		_menu_view.queue_redraw()
	return true


func open_operator_menu() -> void:
	var web := OS.has_feature("web")
	_menu = OperatorMenu.new(booth, 1 if web else DisplayServer.get_screen_count())
	if web:
		_menu.hidden = [OperatorMenu.Item.SCREEN, OperatorMenu.Item.FULLSCREEN]
	_menu.ignore_held(_arrows)
	_menu_idle = 0.0
	_menu_unpressed = 0.0
	_menu_input = [_arrows, false, false]
	_menu_view = OperatorMenuView.new()
	_menu_view.menu = _menu
	_tell_unsaved()
	_menu_view.z_index = 20
	add_child(_menu_view)
	get_tree().paused = true
	sound.hushed = true # sound runs while the tree is paused, so hold the music by hand


## The game goes on without the file; only the operator is told, in the menu.
func _save_booth() -> void:
	_booth_unsaved = booth.save(booth_path) != OK
	if _booth_unsaved:
		push_warning("booth settings not writable: %s" % booth_path)
	_tell_unsaved()


func _tell_unsaved() -> void:
	if is_instance_valid(_menu_view):
		_menu_view.settings_unsaved = _booth_unsaved
		_menu_view.boards_unsaved = cats.unsaved or bosses.unsaved


func close_operator_menu() -> void:
	_save_booth()
	if is_instance_valid(_menu_view):
		_menu_view.queue_free()
	_menu = null
	_menu_view = null
	get_tree().paused = false
	sound.hushed = false
	# The press that closed the menu must not reach the game as well.
	flow.swallow_press()
	if run != null:
		run.swallow_press()


func is_operator_menu_open() -> bool:
	return _menu != null


## Selects a menu item directly (tests).
func menu_select(item: OperatorMenu.Item) -> void:
	_menu.selected = item


## Puts the booth settings into effect; the workday length from the next day on.
func _apply_booth() -> void:
	boss_toggle.enabled = booth.press_is_hold()
	_tuning.set_workday(booth.day_length, load(TUNING_PATH))
	if sound != null:
		sound.volume = booth.volume
		sound.music_enabled = booth.music
	if _office != null:
		_office.shake_enabled = booth.shake and not _no_shake
	_apply_window()


## Monitor and full screen. Moving a full-screen window to another monitor
## is unreliable, so drop to a window, move it, then go full screen again.
func _apply_window() -> void:
	if OS.has_feature("web") or DisplayServer.get_name() == "headless":
		return
	var mode := BoothConfig.window_mode(booth.fullscreen, OS.has_feature("template"), false)
	var move := booth.screen < DisplayServer.get_screen_count() and DisplayServer.window_get_current_screen() != booth.screen
	if move and OS.has_feature("template"):
		if DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_WINDOWED:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		DisplayServer.window_set_current_screen(booth.screen)
	if mode >= 0 and DisplayServer.window_get_mode() != mode:
		DisplayServer.window_set_mode(mode)


## One frame of the booth with both buttons; tests call this directly.
func tick(dt: float, cat_held: bool, boss_held: bool) -> void:
	if _menu != null:
		return
	if demo:
		if screen == S.PLAY:
			_step_run(dt, false, false)
			_tick_exit(dt)
		elif flow.screen_time >= DEMO_SCORE_TIME:
			flow.start_play()
		else:
			flow.screen_time += dt
		_overlay.queue_redraw()
		return
	_boss_raw = boss_held
	# "Press to hold" is for the two screens where the boss holds; elsewhere a
	# press is a press.
	var boss_down := boss_toggle.filter(boss_held) if screen in [S.PLAY, S.NAME] else boss_held
	# While the fired cat walks out the day is over: a press then takes no side over.
	if screen != S.PLAY or run == null or not run.is_over:
		var new_cat := screen == S.PLAY and not human_cat
		var new_boss := screen == S.PLAY and not human_boss
		flow.tick(dt, cat_held, boss_down)
		if new_cat and human_cat and run != null:
			run.spare_newcomer()
		if new_boss and human_boss and run != null:
			run.take_over_boss()
	if screen == S.PLAY and run != null:
		_step_run(dt, cat_held, boss_down)
		# The look is over, or never began: the next press starts a new one.
		if run != null and not run.boss.follows_button() and not run.boss.waiting():
			boss_toggle.reset(boss_held)
		_tick_exit(dt)
		if run != null: # a day that just ended may have gone back to attract
			sound.mix(run.is_playing(), run.pot.tier())
	elif screen == S.ATTRACT:
		_tick_attract(dt)
	board.live_score = run.score if screen == S.PLAY and run != null else -1
	board.mark_place = _mark_place if screen == S.BOARD else 0
	_overlay.queue_redraw()


## The demo day runs only while the attract shows it, fresh each time.
func _tick_attract(dt: float) -> void:
	var showing := flow.attract_phase(cats.today_start()) == BoothFlow.AttractPhase.DEMO
	if showing and _demo_script == null:
		_start(true)
	elif not showing and _demo_script != null:
		_clear_run()
	if _demo_script != null:
		_office.press_is_hold = boss_toggle.enabled
		var press := _demo_script.decide(run, _day_time(dt))
		run.step(dt, press.x > 0.5, press.y > 0.5)


func _step_run(dt: float, cat_held: bool, boss_held: bool) -> void:
	_office.bot_cat = not human_cat
	_office.bot_boss = not human_boss
	_office.press_is_hold = boss_toggle.enabled
	var cat_down := cat_held if human_cat else _cat_bot.decide(run, _day_time(dt))
	var boss_down := boss_held if human_boss else _boss_bot.decide(run, _day_time(dt))
	run.step(dt, cat_down, boss_down)


## The part of a frame the day takes (a slow one is slowed down, never skipped). The bots and
## the demo's script count by it: on a slow computer they would otherwise let go too soon.
func _day_time(dt: float) -> float:
	return minf(dt, run.tuning.max_step)


func _on_screen(next: BoothFlow.Screen) -> void:
	# A latched hold never carries from one screen into the next.
	boss_toggle.reset(_boss_raw)
	sound.music(next == S.PLAY and not demo)
	if next == S.PLAY and not demo:
		sound.play(&"confirm")
	match next:
		S.PLAY:
			_mark_name = "" # the name signed after an earlier day
			_mark_place = 0
			_start()
			# A button still down as the day starts only said "me!": no tap, no bluff, no cup.
			if human_cat:
				run.swallow_press()
			if human_boss:
				run.boss.swallow_press()
		S.ATTRACT:
			_clear_run()
		S.NAME:
			_mark_name = ""
			_mark_place = 0


func _clear_run() -> void:
	if _office != null:
		_office.queue_free()
		_office = null
	run = null
	_exit_left = 0.0
	_cues = null
	_demo_script = null
	_cat_bot = null
	_boss_bot = null


## A real day, or (attract_demo) the scripted demo day, which is never logged.
func _start(attract_demo := false) -> void:
	_clear_run()
	_seed += 1
	# A copy: a workday length changed in the menu is for the next day, not this one.
	run = Run.new(_tuning.duplicate())
	if attract_demo:
		_demo_script = DemoScript.new()
	else:
		run.finished.connect(_on_finished)
		if not demo:
			_cues = SoundCues.new(run, sound.play)
	_cat_bot = CatBot.new(_seed, _cat_skill)
	_boss_bot = BossBot.new(_seed, _boss_skill)
	_office = Office.new()
	_office.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(_office)
	move_child(_office, 0)
	_office.setup(run, _seed)
	_office.shake_enabled = booth.shake and not _no_shake
	# The demo has its own strip; no "bot, press to play" tags over it.
	_office.bot_cat = not human_cat and not attract_demo
	_office.bot_boss = not human_boss and not attract_demo
	# Its caption tells the story; one more hint at the pot would only crowd it.
	_office.pot_kept = attract_demo


func _on_finished(score: int, cause: StringName) -> void:
	_cause = cause
	SessionLog.append(session_path, SessionLog.format_row(int(Time.get_unix_time_from_system()), run, cause, mode()))
	# A fired cat walks out with his box first; the timesheet follows.
	if cause == &"fired":
		_exit_score = score
		_exit_left = run.tuning.catch_freeze + Office.EXIT_TIME
		return
	_show_result(score, cause)


func _tick_exit(dt: float) -> void:
	if _exit_left <= 0.0:
		return
	_exit_left -= dt
	if _exit_left <= 0.0:
		_exit_left = 0.0
		_show_result(_exit_score, _cause)


func _show_result(score: int, cause: StringName) -> void:
	if demo:
		flow.screen = S.RESULT
		flow.screen_time = 0.0
		return
	flow.run_finished(score, cause, minutes_left(run), cats.today_start(), run.own_fun(), run.boss_signs())


## Office minutes left before 18:00 when the day ended.
static func minutes_left(day: Run) -> int:
	return DayStats.DAY_MINUTES - DayStats.office_minutes(day.elapsed, day.tuning.day_length)


func _on_name(side: StringName, name: String, value: int) -> void:
	_mark_name = ScoreTable.clean_name(name)
	sound.play(&"confirm")
	var place := (cats if side == &"cat" else bosses).submit(name, value)
	_mark_place = place if side == &"cat" else 0
	board.redraw() # the boss's name changes nothing else the window looks at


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
				ResultTimesheet.paint(_overlay, run, _cause, flow.result_takes_press(), mode(), flow.signer() != &"")
		S.NAME:
			_draw_name()
		S.BOARD:
			DayBoard.paint(_overlay, cats.table, bosses.table, cats.today_start(), _mark_place)


## The two sides, each above its own button: press yours to play it.
func _draw_title() -> void:
	# The office itself, dimmed, with each player's character over their button.
	if SpriteBook.draw_prop(_overlay, &"room", Vector2.ZERO, Color(0.55, 0.55, 0.6)):
		Office.draw_clock_hands(_overlay, 0.0, Color(0.55, 0.55, 0.6))
		SpriteBook.draw(_overlay, &"boss_look", Vector2(34, 184), 0.0)
		SpriteBook.draw(_overlay, &"cat_party", Vector2(282, 180), flow.screen_time)
	else:
		_overlay.draw_rect(Rect2(0, 0, 320, 180), Style.WALL)
		_overlay.draw_rect(Rect2(160, 0, 160, 180), Style.FLOOR)
	SpriteBook.draw_frame(_overlay, &"note", Rect2(88, 6, 144, 36))
	Style.title(_overlay, Vector2(0, 25), "BUSY CAT", 16, Style.INK, HORIZONTAL_ALIGNMENT_CENTER, 320)
	Style.text(_overlay, Vector2(0, 37), "a duel at the office", Style.CALM, HORIZONTAL_ALIGNMENT_CENTER, 320)
	var cards := side_cards(tuning_now().quota, boss_toggle.enabled)
	_draw_side(Vector2(58, 52), "< BOSS", cards[&"boss"], human_boss, _start_tag(&"boss"))
	_draw_side(Vector2(162, 52), "CAT >", cards[&"cat"], human_cat, _start_tag(&"cat"))
	if screen == S.JOIN:
		var left := maxf(_tuning.join_wait - flow.screen_time, 0.0)
		SpriteBook.draw_frame(_overlay, &"note", Rect2(70, 155, 180, 15))
		_card_text(Vector2(0, 166), "second player? %s now  %d" % [_press(), ceili(left)], Style.DANGER, 320)
	else:
		SpriteBook.draw_frame(_overlay, &"note", Rect2(70, 155, 180, 15))
		Style.text(_overlay, Vector2(0, 166), "alone? a bot plays the other side", Style.CALM, HORIZONTAL_ALIGNMENT_CENTER, 320)


## What each side does and needs; the last line is the goal.
static func side_cards(quota: int, press_is_hold := false) -> Dictionary:
	var boss := ["TAP = look", "TAP TAP = bluff"] if press_is_hold else ["HOLD = look", "TAP = bluff"]
	return {
		&"boss": boss + ["3 catches / low FUN"],
		&"cat": ["TAP = party", "stop if he looks", "%d FUN by 18:00" % quota],
	}


## A button is pressed, a screen is tapped.
func _press() -> String:
	return "tap" if touch else "press"


## What this side has to press now.
func _start_tag(side: StringName) -> String:
	return Office.start_tag(side, "join" if screen == S.JOIN else "start", touch, Controls.has_pad(side), Controls.shared_pad(), web)


## One side's card: its name, its three lines and what to press, or READY once somebody has.
## The last line never blinks: a newcomer who looks up in the wrong half second misses it.
func _draw_side(at: Vector2, name: String, lines: Array, joined: bool, press: String) -> void:
	if not SpriteBook.draw_frame(_overlay, &"note", Rect2(at, CARD)):
		_overlay.draw_rect(Rect2(at, CARD), Style.PAPER)
	_card_title(at + Vector2(0, 16), name, Style.ACCENT_TEXT if joined else Style.INK, CARD.x)
	for i in lines.size():
		_card_text(at + Vector2(0, 31 + i * 13), lines[i], Style.CALM if i == lines.size() - 1 else Style.INK, CARD.x)
	_card_text(at + Vector2(0, 71), "READY" if joined else press, Style.ACCENT_TEXT if joined else Style.DANGER, CARD.x)


## The words of the title and of the demo's strip go through these two, so a test can see
## what is written and where.
func _card_title(pos: Vector2, s: String, color: Color, width: float) -> void:
	Style.title(_overlay, pos, s, 8, color, HORIZONTAL_ALIGNMENT_CENTER, width)


func _card_text(pos: Vector2, s: String, color: Color, width: float) -> void:
	Style.text(_overlay, pos, s, color, HORIZONTAL_ALIGNMENT_CENTER, width)


## How a letter is spun and how it is set.
static func name_help(press_is_hold: bool) -> Array[String]:
	if press_is_hold:
		return ["TAP = spin the letter", "TAP again = set"]
	return ["HOLD = spin the letter", "let go = set"]


## The winner signs today's board: hold to spin a letter, let go to set it.
func _draw_name() -> void:
	if not SpriteBook.draw_prop(_overlay, &"room", Vector2.ZERO, Color(0.45, 0.45, 0.5)):
		_overlay.draw_rect(Rect2(0, 0, 320, 180), Style.WALL)
	else:
		Office.draw_clock_hands(_overlay, DayStats.DAY_MINUTES, Color(0.45, 0.45, 0.5))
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
		Style.title(_overlay, Vector2(x, 96), name[i], 16, Style.ACCENT_TEXT if current else Style.INK, HORIZONTAL_ALIGNMENT_CENTER, 20)
		if current:
			_overlay.draw_rect(Rect2(x + 2, 100, 16, 2), Style.ACCENT)
			var bob := roundf(sin(flow.screen_time * 6.0))
			if not SpriteBook.draw_prop(_overlay, &"sign_here", Vector2(x - 17, 64 + bob)):
				Style.text(_overlay, Vector2(x, 76 + bob), "v", Style.DANGER, HORIZONTAL_ALIGNMENT_CENTER, 20)
			var p := spin.lock_progress()
			if p > 0.0:
				_overlay.draw_rect(Rect2(x + 2, 104, 16 * p, 2), Style.CALM)
	var help := name_help(boss_toggle.enabled and not cat)
	Style.text(_overlay, Vector2(0, 122), help[0], Style.INK, HORIZONTAL_ALIGNMENT_CENTER, 320)
	Style.text(_overlay, Vector2(0, 134), "%s  (%d s)" % [help[1], flow.name_seconds_left()], Style.CALM, HORIZONTAL_ALIGNMENT_CENTER, 320)


## Over the demo day: what is happening, and how to join.
func _draw_demo() -> void:
	if run == null:
		return
	SpriteBook.draw_frame(_overlay, &"note", DEMO_STRIP)
	# The words stay; only their colour changes, every half second, to catch a passer-by's eye.
	var red := int(flow.screen_time * 2.0) % 2 == 0
	_card_text(Vector2(0, Hud.HEIGHT + 12), "DEMO – %s to play" % _press(), Style.DANGER if red else Style.INK, 320)
	var line := DemoScript.caption(run.boss.phase, run.pot.mult())
	var w := Style.text_width(line) + 14
	SpriteBook.draw_frame(_overlay, &"stamp" if run.boss.phase == BossMove.Phase.LOOK else &"note", Rect2(160 - w / 2, 158, w, 16))
	Style.text(_overlay, Vector2(0, 169), line, Style.INK, HORIZONTAL_ALIGNMENT_CENTER, 320)
