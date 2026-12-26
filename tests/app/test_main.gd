extends GdUnitTestSuite
## The short loop: title → a workday → the timesheet → again, with two buttons.

const DT := 1.0 / 60.0
const LOG := "user://test_main_sessions.csv"
const CATS := "user://test_main_cats.json"
const BOSSES := "user://test_main_bosses.json"
const BOOTH := "user://test_main_booth.cfg"

var main: Main


func before_test() -> void:
	_remove_files()
	main = auto_free(load("res://scenes/main.tscn").instantiate())
	main.session_path = LOG
	main.cats_path = CATS
	main.bosses_path = BOSSES
	main.booth_path = BOOTH
	main.demo = false
	add_child(main)
	main.tick(DT, false, false)


func after_test() -> void:
	_remove_files()


## The boards keep copies beside them (.bak, .tmp); a clean start has none.
func _remove_files() -> void:
	for path in [LOG, CATS, BOSSES, BOOTH]:
		for ending in ["", ".bak", ".tmp"]:
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path + ending))


func _ticks(seconds: float, cat: bool, boss := false) -> void:
	var t := 0.0
	while t < seconds:
		main.tick(DT, cat, boss)
		t += DT


func test_starts_on_the_title() -> void:
	assert_int(main.screen).is_equal(BoothFlow.Screen.ATTRACT)
	assert_object(main.run).is_null()


func test_the_cat_button_starts_a_day_as_the_cat() -> void:
	main.tick(DT, true, false)
	_ticks(3.1, false)
	assert_int(main.screen).is_equal(BoothFlow.Screen.PLAY)
	assert_bool(main.human_cat).is_true()
	assert_bool(main.human_boss).is_false()


func test_the_boss_button_starts_a_day_as_the_boss() -> void:
	main.tick(DT, false, true)
	_ticks(3.1, false)
	assert_int(main.screen).is_equal(BoothFlow.Screen.PLAY)
	assert_bool(main.human_boss).is_true()
	assert_bool(main.human_cat).is_false()


func test_the_bot_boss_plays_against_a_lone_cat() -> void:
	main.tick(DT, true, false)
	_ticks(3.1, false)
	var phases: Array = []
	main.run.boss.phase_changed.connect(func(p): phases.append(p))
	_ticks(8.0, false)
	assert_array(phases).contains([BossMove.Phase.HINT])


func test_pressing_the_other_button_joins_the_duel() -> void:
	main.tick(DT, true, false)
	_ticks(4.0, false)
	assert_bool(main.human_boss).is_false()
	main.tick(DT, false, true)
	assert_bool(main.human_boss).is_true()


func test_an_abandoned_day_is_logged_and_goes_back_to_attract() -> void:
	main.tick(DT, true, true)
	_ticks(25.0, false) # both walk away: the run ends as idle
	assert_int(main.screen).is_equal(BoothFlow.Screen.ATTRACT)
	var lines := FileAccess.get_file_as_string(LOG).strip_edges().split("\n")
	assert_int(lines.size()).is_equal(2)
	assert_str(lines[1]).contains(",idle,")


func test_a_held_button_does_not_skip_the_timesheet() -> void:
	main.tick(DT, true, false)
	_ticks(3.1, false)
	_ticks(70.0, true) # a backpack on the cat's button: the day runs out
	assert_int(main.screen).is_not_equal(BoothFlow.Screen.PLAY)
	assert_int(main.screen).is_not_equal(BoothFlow.Screen.ATTRACT)


func test_a_button_held_all_the_way_round_starts_no_second_day() -> void:
	main.tick(DT, true, false)
	_ticks(3.1, false)
	var days := 0
	main.flow.screen_changed.connect(func(s): days += int(s == BoothFlow.Screen.PLAY))
	_ticks(120.0, true)
	assert_int(days).is_equal(0)
	assert_int(main.screen).is_equal(BoothFlow.Screen.ATTRACT)


func test_back_on_attract_no_nodes_of_the_day_are_left() -> void:
	var before := main.get_child_count()
	main.tick(DT, true, false)
	_ticks(3.1, false)
	assert_int(main.get_child_count()).is_greater(before)
	_ticks(120.0, false)
	main.flow.screen_time = 0.0 # back on the title, before the demo day starts
	main.tick(DT, false, false)
	await get_tree().process_frame
	assert_int(main.screen).is_equal(BoothFlow.Screen.ATTRACT)
	assert_int(main.get_child_count()).is_equal(before)
	assert_object(main.run).is_null()


func test_a_human_cat_win_is_signed_on_the_cats_board() -> void:
	main.tick(DT, true, false)
	_ticks(3.1, false)
	main.run.score = 99999
	main.run.elapsed = main.run.tuning.day_length
	main.tick(DT, false, false)
	assert_int(main.screen).is_equal(BoothFlow.Screen.RESULT)
	_ticks(7.0, false)
	assert_int(main.screen).is_equal(BoothFlow.Screen.NAME)
	_ticks(16.0, false)
	assert_int(main.screen).is_equal(BoothFlow.Screen.BOARD)
	assert_int(main.cats.table.top(1)[0]["score"]).is_greater_equal(99999)


func test_release_then_press_starts_a_fresh_day() -> void:
	main.tick(DT, true, true)
	var first := main.run
	_ticks(26.5, false)
	main.tick(DT, true, true)
	assert_int(main.screen).is_equal(BoothFlow.Screen.PLAY)
	assert_object(main.run).is_not_same(first)
	assert_float(main.run.elapsed).is_less(0.1)


func test_a_lone_press_waits_for_a_second_player() -> void:
	main.tick(DT, true, false)
	assert_int(main.screen).is_equal(BoothFlow.Screen.JOIN)
	_ticks(1.0, false)
	main.tick(DT, false, true)
	assert_int(main.screen).is_equal(BoothFlow.Screen.PLAY)
	assert_str(String(main.mode())).is_equal("duel")


func test_with_no_second_player_a_bot_takes_the_other_side() -> void:
	main.tick(DT, false, true)
	_ticks(3.1, false)
	assert_int(main.screen).is_equal(BoothFlow.Screen.PLAY)
	assert_str(String(main.mode())).is_equal("boss_vs_bot")


func test_the_log_records_the_mode_and_winner() -> void:
	main.tick(DT, true, false)
	_ticks(3.1, false)
	_ticks(70.0, true)
	var lines := FileAccess.get_file_as_string(LOG).strip_edges().split("\n")
	assert_str(lines[1]).contains(",cat_vs_bot,")


func test_with_toggle_hold_one_press_keeps_the_boss_looking() -> void:
	main.boss_toggle.enabled = true
	main.tick(DT, false, true)
	_ticks(3.1, false)
	assert_int(main.screen).is_equal(BoothFlow.Screen.PLAY)
	main.tick(DT, false, true) # one press: the boss holds
	_ticks(1.2, false)
	assert_int(main.run.boss.looks).is_equal(1) # the bot cat may be caught, so not the phase


func test_attract_plays_a_demo_day_that_is_never_logged() -> void:
	var tuning := Tuning.new()
	_ticks(tuning.attract_title_time + 4.0, false)
	assert_int(main.flow.attract_phase()).is_equal(BoothFlow.AttractPhase.DEMO)
	assert_object(main.run).is_not_null()
	assert_int(main.run.strikes).is_equal(1)
	assert_bool(FileAccess.file_exists(LOG)).is_false()


func test_a_press_during_the_demo_starts_a_fresh_real_day() -> void:
	_ticks(Tuning.new().attract_title_time + 4.0, false)
	main.tick(DT, true, true)
	assert_int(main.screen).is_equal(BoothFlow.Screen.PLAY)
	assert_int(main.run.strikes).is_equal(0)
	assert_float(main.run.elapsed).is_less(0.1)


func _esc(seconds: float) -> void:
	var t := 0.0
	while t < seconds:
		main.operator_input(DT, true, Vector2.ZERO, false)
		t += DT
	main.operator_input(DT, false, Vector2.ZERO, false)


func test_holding_esc_two_seconds_opens_the_menu_and_pauses_the_day() -> void:
	main.tick(DT, true, true)
	_esc(1.0)
	assert_bool(main.is_operator_menu_open()).is_false()
	_esc(2.1)
	assert_bool(main.is_operator_menu_open()).is_true()
	var at := main.run.elapsed
	main.operator_input(DT, false, Vector2.ZERO, false)
	main.tick(DT, true, true)
	assert_float(main.run.elapsed).is_equal(at)
	main.operator_input(DT, true, Vector2.ZERO, false) # a fresh Esc closes it
	assert_bool(main.is_operator_menu_open()).is_false()
	main.get_tree().paused = false


func test_the_menu_sets_the_workday_and_saves_it() -> void:
	_esc(2.1)
	main.operator_input(DT, false, Vector2.DOWN, false)
	main.operator_input(DT, false, Vector2.RIGHT, false)
	main.operator_input(DT, true, Vector2.ZERO, false)
	main.get_tree().paused = false
	assert_float(BoothConfig.load_from(BOOTH).day_length).is_equal(75.0)
	main.tick(DT, false, false)
	main.tick(DT, true, true)
	assert_float(main.run.tuning.day_length).is_equal(75.0)
	assert_float((load("res://data/tuning.tres") as Tuning).day_length).is_equal(60.0)


func test_reset_in_the_menu_clears_both_boards() -> void:
	main.cats.submit("MIA", 2000)
	main.bosses.submit("REX", 300)
	_esc(2.1)
	main.menu_select(OperatorMenu.Item.RESET)
	main.operator_input(DT, false, Vector2.ZERO, true)
	main.operator_input(DT, false, Vector2.ZERO, false)
	main.operator_input(DT, false, Vector2.ZERO, true)
	main.close_operator_menu()
	assert_array(main.cats.table.top(5)).is_empty()
	assert_array(main.bosses.table.top(1)).is_empty()


func test_the_menu_turns_on_press_to_hold_for_the_boss() -> void:
	_esc(2.1)
	assert_bool(main.boss_toggle.enabled).is_false() # opening the menu changes nothing
	main.operator_input(DT, false, Vector2.RIGHT, false)
	main.close_operator_menu()
	assert_bool(main.boss_toggle.enabled).is_true()


func test_tests_never_open_a_board_window() -> void:
	main.board.refresh()
	assert_object(main.board.window).is_null()
	assert_bool(main.flow.inline_board).is_true()


func test_the_board_hears_the_fun_of_the_day_being_played() -> void:
	main.tick(DT, true, false)
	_ticks(3.1, false)
	main.run.score = 321
	main.tick(DT, false, false)
	assert_int(main.board.live_score).is_equal(321)


func test_the_attract_demo_makes_no_sound() -> void:
	_ticks(Tuning.new().attract_title_time + 4.0, false)
	assert_int(main.run.strikes).is_equal(1)
	assert_array(main.sound.played).is_empty()
	assert_bool(main.sound.music_playing()).is_false()


func test_a_real_day_sounds_and_plays_music() -> void:
	main.tick(DT, true, false)
	_ticks(3.1, false)
	assert_bool(main.sound.music_playing()).is_true()
	main.tick(DT, true, false)
	assert_array(main.sound.played).contains([&"tap"])


func test_the_menu_volume_reaches_the_sound() -> void:
	main.booth.volume = 0.3
	main.booth.music = false
	main.call("_apply_booth")
	assert_float(main.sound.volume).is_equal_approx(0.3, 0.001)
	assert_bool(main.sound.music_enabled).is_false()


func test_shake_off_in_the_menu_reaches_the_office() -> void:
	main.booth.shake = false
	main.call("_apply_booth")
	main.tick(DT, true, false)
	_ticks(3.1, false)
	assert_bool(main.get("_office").shake_enabled).is_false()


func test_a_fired_cat_walks_out_before_the_timesheet() -> void:
	main.tick(DT, true, false)
	_ticks(3.1, false)
	main.run._finish(&"fired")
	main.tick(DT, false, false)
	assert_int(main.screen).is_equal(BoothFlow.Screen.PLAY)
	_ticks(Office.EXIT_TIME, false)
	assert_int(main.screen).is_equal(BoothFlow.Screen.PLAY)
	_ticks(main.run.tuning.catch_freeze + 0.1, false)
	assert_int(main.screen).is_equal(BoothFlow.Screen.RESULT)


func test_qa_state_follows_the_booth_from_title_into_a_day() -> void:
	var s := main.qa_state()
	assert_str(s.screen).is_equal("attract")
	assert_bool(s.has("score")).is_false()
	_ticks(0.6, false)
	_ticks(0.1, true)
	_ticks(3.5, false)
	s = main.qa_state()
	assert_str(s.screen).is_equal("play")
	assert_str(s.mode).is_equal("cat_vs_bot")
	assert_str(s.boss).is_equal("away")
	assert_int(s.cups).is_equal(main.run.tuning.cups)


func test_a_lone_cat_who_walks_away_leaves_a_day_that_plays_out_and_returns_to_attract() -> void:
	main.tick(DT, true, false)
	_ticks(3.1, false)
	assert_str(String(main.mode())).is_equal("cat_vs_bot")
	# The bot boss keeps pressing, so the day runs to 18:00; nobody signs a bot's win.
	_ticks(95.0, false)
	assert_int(main.screen).is_equal(BoothFlow.Screen.ATTRACT)
	assert_int(main.bosses.table.top(9).size()).is_equal(0)


func test_a_lone_boss_out_of_cups_can_wait_the_day_out() -> void:
	main.tick(DT, false, true)
	_ticks(3.1, false)
	main.run.boss.cups_left = 0
	_ticks(30.0, false) # waits, presses nothing
	assert_int(main.screen).is_equal(BoothFlow.Screen.PLAY)


func test_losing_focus_lets_go_of_every_button() -> void:
	main.tick(DT, true, false)
	_ticks(3.1, false)
	_touch(0, 20.0, true)
	main._process(DT)
	Input.action_press(&"boss")
	main._notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	assert_bool(main._point_held(true)).is_false()
	assert_bool(Input.is_action_pressed(&"boss")).is_false()


func _touch(index: int, x: float, pressed: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = index
	e.position = Vector2(x, 90)
	e.pressed = pressed
	main._input(e)


func test_a_tap_shorter_than_a_frame_still_counts_for_one_frame() -> void:
	_touch(0, 300.0, true)
	_touch(0, 300.0, false) # down and up before the next frame
	assert_bool(main._point_held(false)).is_true()
	assert_bool(main._point_held(true)).is_false()
	main._process(DT)
	assert_bool(main._point_held(false)).is_false()


func test_quick_taps_on_the_cat_half_start_a_day_and_count_in_it() -> void:
	_ticks(0.6, false)
	# What _process does with the touch points, without the global Input state.
	_touch(0, 300.0, true)
	_touch(0, 300.0, false)
	main.tick(DT, main._point_held(false), main._point_held(true))
	assert_int(main.screen).is_equal(BoothFlow.Screen.JOIN)
	assert_bool(main.human_cat).is_true()
	assert_bool(main.human_boss).is_false()


## Ten frames a second and more taps than that leaves room for: the finger, or the key, comes up
## and goes down again between two frames, and both frames find it down.
func test_fast_taps_on_a_slow_computer_all_count() -> void:
	main.set_process(false)
	main.tick(DT, true, false)
	_ticks(3.1, false)
	assert_int(main.run.stats.taps).is_equal(0)
	for i in 3: # whole taps in frames that follow each other
		_touch(0, 300.0, true)
		_touch(0, 300.0, false)
		main._process(0.1)
	assert_int(main.run.stats.taps).is_equal(3)
	main._process(0.1)
	for i in 3: # down in every frame, let go in between
		_touch(0, 300.0, true)
		main._process(0.1)
		_touch(0, 300.0, false)
	assert_int(main.run.stats.taps).is_equal(6)
	main._process(0.1)
	for i in 3:
		await get_tree().process_frame
		Input.action_press(&"cat")
		Input.action_release(&"cat")
		main._process(0.1)
	assert_int(main.run.stats.taps).is_equal(9)
	await get_tree().process_frame
	main._process(0.1)
	# A second finger beside one that stays down is no new tap, as with two keys.
	_touch(0, 300.0, true)
	main._process(0.1)
	_touch(1, 290.0, true)
	main._process(0.1)
	_touch(1, 290.0, false)
	assert_int(main.run.stats.taps).is_equal(10)
	# At full speed that is a button that bounces, not a finger.
	_touch(0, 300.0, false)
	_touch(0, 300.0, true)
	main._process(DT)
	assert_int(main.run.stats.taps).is_equal(10)
	_touch(0, 300.0, false)


## The same for the boss: two quick taps are a bluff and a press too soon, not one long hold.
func test_fast_taps_of_the_boss_on_a_slow_computer_are_no_hold() -> void:
	main.set_process(false)
	main.tick(DT, false, true)
	_ticks(3.1, false)
	for i in 8:
		_touch(0, 20.0, true)
		main._process(0.1)
		_touch(0, 20.0, false)
	assert_int(main.run.boss.fakes).is_greater(0)
	assert_int(main.run.boss.looks).is_equal(0)
	assert_int(main.run.boss.cups_left).is_equal(main.run.tuning.cups)


## A finger and a key on one side are one button: as long as either stays down, the other coming
## or going is no new press, however slow the frame.
func test_a_slow_frame_does_not_lift_a_held_button_for_a_second_source() -> void:
	main.set_process(false)
	main.tick(DT, false, true)
	_ticks(3.1, false)
	for held: String in ["key", "finger"]:
		_until_the_boss_can_turn()
		if held == "key":
			_key(KEY_Z, true)
		else:
			_touch(0, 20.0, true)
		for i in 60:
			await get_tree().process_frame
			main._process(0.1)
			if main.run.boss.phase == BossMove.Phase.TURN:
				break
		assert_int(main.run.boss.phase).is_equal(BossMove.Phase.TURN)
		var called_off := main.run.boss.called_off
		await get_tree().process_frame
		if held == "key":
			_touch(1, 30.0, true)
		else:
			_key(KEY_Z, true)
		main._process(0.1)
		assert_int(main.run.boss.phase).override_failure_message("held by the %s" % held).is_equal(BossMove.Phase.TURN)
		assert_int(main.run.boss.called_off).is_equal(called_off)
		_key(KEY_Z, false)
		_touch(0, 20.0, false)
		_touch(1, 30.0, false)


## A gamepad that comes in rebuilds the buttons and presses the held keys again: not a new press.
func test_a_gamepad_coming_in_on_a_slow_frame_does_not_lift_a_held_key() -> void:
	main.set_process(false)
	main.tick(DT, false, true)
	_ticks(3.1, false)
	_until_the_boss_can_turn()
	_key(KEY_Z, true)
	for i in 60:
		await get_tree().process_frame
		main._process(0.1)
		if main.run.boss.phase == BossMove.Phase.TURN:
			break
	await get_tree().process_frame
	main._on_pads_changed(0, true)
	main._process(0.1)
	assert_int(main.run.boss.phase).is_equal(BossMove.Phase.TURN)
	assert_int(main.run.boss.called_off).is_equal(0)
	_key(KEY_Z, false)


func _until_the_boss_can_turn() -> void:
	for i in 600:
		if main.run.boss.ready():
			return
		main.tick(DT, false, false)


func test_the_timesheet_says_where_a_press_goes() -> void:
	assert_str(ResultTimesheet.prompt_text(true)).is_equal("PRESS TO SIGN THE BOARD")
	assert_str(ResultTimesheet.prompt_text(false)).is_equal("PRESS TO SEE THE BOARD")


func test_a_finger_resting_on_the_glass_does_not_block_the_side() -> void:
	_touch(0, 20.0, true)
	main._process(DT)
	assert_bool(main._point_held(true)).is_true()
	var later := Time.get_ticks_msec() + Controls.STUCK_MSEC
	assert_bool(main._point_held(true, later)).is_false()
	_touch(1, 30.0, true) # a player's finger beside it
	assert_bool(main._point_held(true, later)).is_true()


func test_an_operator_menu_left_open_closes_by_itself() -> void:
	# Someone held Esc and walked away: the booth must not stay paused all day.
	main.open_operator_menu()
	for i in 59:
		main.operator_input(1.0, false, Vector2.ZERO, false)
	assert_bool(main.is_operator_menu_open()).is_true()
	main.operator_input(2.1, false, Vector2.ZERO, false)
	assert_bool(main.is_operator_menu_open()).is_false()
	assert_bool(main.get_tree().paused).is_false()


func test_using_the_operator_menu_keeps_it_open() -> void:
	main.open_operator_menu()
	for i in 170:
		main.operator_input(1.0, false, Vector2.DOWN if i % 10 == 0 else Vector2.ZERO, false)
	assert_bool(main.is_operator_menu_open()).is_true()
	main.close_operator_menu()


func test_an_arrow_held_as_the_menu_opens_changes_nothing() -> void:
	# The arrows are game buttons too: a player may be tapping one.
	main.operator_input(DT, false, Vector2.RIGHT, false)
	main.open_operator_menu()
	for i in 5:
		main.operator_input(DT, false, Vector2.RIGHT, false)
	assert_bool(main.booth.toggle_boss).is_false()
	main.close_operator_menu()


func test_esc_held_after_closing_the_menu_does_not_open_it_again() -> void:
	main.open_operator_menu()
	for i in 50:
		main.operator_input(0.1, true, Vector2.ZERO, false)
	assert_bool(main.is_operator_menu_open()).is_false()


func test_the_operator_menu_holds_the_music() -> void:
	main.tick(DT, true, true)
	assert_bool(main.sound.music_playing()).is_true()
	main.open_operator_menu()
	assert_bool(main.sound.music_playing()).is_false()
	main.close_operator_menu()
	assert_bool(main.sound.music_playing()).is_true()


func test_music_switched_off_and_on_in_the_menu_comes_back_to_the_day() -> void:
	main.tick(DT, true, true)
	main.open_operator_menu()
	for on in [false, true]:
		main.booth.music = on
		main.call("_apply_booth")
	main.close_operator_menu()
	assert_bool(main.sound.music_playing()).is_true()


## A day with a person on each side, the boss with "press = hold".
func _toggle_day() -> void:
	main.tick(DT, true, true)
	main.boss_toggle.enabled = true
	_ticks(2.5, false)
	assert_int(main.screen).is_equal(BoothFlow.Screen.PLAY)


func _boss_press() -> void:
	main.tick(DT, false, true)
	main.tick(DT, false, false)


func test_with_press_to_hold_every_look_takes_one_press() -> void:
	_toggle_day()
	for look in 3:
		_boss_press()
		_ticks(6.0, false) # the look runs its full 2 s, then he may turn again
		assert_int(main.run.boss.looks).is_equal(look + 1)


func test_with_press_to_hold_a_press_during_the_cooldown_waits_for_its_end() -> void:
	_toggle_day()
	_boss_press()
	_ticks(0.25 + 0.6 + 2.0 + 0.3 + 0.2, false) # back turned, 1.5 s before he may turn again
	_boss_press()
	assert_int(main.run.boss.looks).is_equal(1)
	_ticks(1.5 + 0.25 + 0.6 + 2.0 + 0.3, false)
	assert_int(main.run.boss.looks).is_equal(2)
	# One press, one look: nothing is left latched for a third.
	_ticks(3.0, false)
	assert_int(main.run.boss.looks).is_equal(2)


func test_with_press_to_hold_two_quick_presses_are_a_fake() -> void:
	_toggle_day()
	_boss_press()
	_boss_press()
	assert_int(main.run.boss.fakes).is_equal(1)


func test_with_press_to_hold_one_press_moves_on_from_the_timesheet() -> void:
	_toggle_day()
	main.run._finish(&"under_quota")
	_ticks(0.3, false)
	_boss_press() # too early, during the lock
	_ticks(1.2, false)
	assert_int(main.screen).is_equal(BoothFlow.Screen.RESULT)
	_boss_press()
	assert_int(main.screen).is_equal(BoothFlow.Screen.BOARD)


func test_a_flickering_key_does_not_hold_the_operator_menu() -> void:
	main.open_operator_menu()
	for i in 185:
		main.operator_input(1.0, false, Vector2.DOWN if i % 2 == 0 else Vector2.ZERO, false)
	assert_bool(main.is_operator_menu_open()).is_false()


func test_a_new_workday_length_starts_with_the_next_day() -> void:
	# The operator changes it in the menu while someone is playing.
	main.tick(DT, true, true)
	main.run.elapsed = 50.0
	main.booth.day_length = 45.0
	main.call("_apply_booth")
	main.tick(DT, false, false)
	assert_bool(main.run.is_over).is_false()
	assert_float(main.run.tuning.day_length).is_equal(60.0)
	main.flow.to_attract()
	main.flow.start_play()
	assert_float(main.run.tuning.day_length).is_equal(45.0)


func test_the_quota_and_the_cups_follow_the_workday_length() -> void:
	# 1:00 is the balanced day; the others keep its FUN per minute, and he gets
	# a cup more or less for every 15 s.
	for row in [[45.0, 1240, 5], [60.0, 1650, 6], [75.0, 2060, 7], [90.0, 2480, 8], [60.0, 1650, 6]]:
		main.booth.day_length = row[0]
		main.call("_apply_booth")
		main.flow.to_attract()
		main.flow.start_play()
		assert_int(main.run.tuning.quota).override_failure_message("quota at %s" % row[0]).is_equal(row[1])
		assert_int(main.run.boss.cups_left).override_failure_message("cups at %s" % row[0]).is_equal(row[2])


func test_qa_windows_is_plain_json_without_a_board_window() -> void:
	var state: Dictionary = JSON.parse_string(JSON.stringify(main.call("_qa_windows")))
	assert_array(state["board"]).is_empty()
	assert_int(int(state["board_screen"])).is_equal(-1)
	assert_int((state["window"] as Array).size()).is_equal(4)


func test_a_press_while_the_fired_cat_walks_out_takes_no_side_over() -> void:
	main.tick(DT, true, false)
	_ticks(3.1, false)
	main.run.strikes = main.run.tuning.strikes_to_fire
	main.run._finish(&"fired")
	main.tick(DT, false, false)
	main.tick(DT, false, true)
	_ticks(0.3, false)
	assert_bool(main.human_boss).is_false()
	_ticks(3.0, false)
	assert_int(main.screen).is_equal(BoothFlow.Screen.RESULT)
	assert_str(String(main.flow.signer())).is_equal("")


func test_the_board_marks_only_a_name_signed_after_this_day() -> void:
	main.set("_mark_name", "MIA")
	main.tick(DT, true, false)
	_ticks(3.1, false)
	assert_str(main.get("_mark_name")).is_equal("")


func test_closing_the_menu_with_enter_is_not_a_tap() -> void:
	main.tick(DT, true, false)
	_ticks(3.1, false)
	var taps := main.run.stats.taps
	main.open_operator_menu()
	main.operator_input(DT, false, Vector2.ZERO, false)
	main.menu_select(OperatorMenu.Item.CLOSE)
	main.operator_input(DT, false, Vector2.ZERO, true)
	assert_bool(main.is_operator_menu_open()).is_false()
	main.tick(DT, true, false) # Enter is still down
	assert_int(main.run.stats.taps).is_equal(taps)


func test_closing_the_menu_with_enter_on_the_title_does_not_join() -> void:
	_ticks(1.0, false)
	main.open_operator_menu()
	main.operator_input(DT, false, Vector2.ZERO, false)
	main.menu_select(OperatorMenu.Item.CLOSE)
	main.operator_input(DT, false, Vector2.ZERO, true)
	main.tick(DT, true, false) # Enter is still down
	assert_int(main.screen).is_equal(BoothFlow.Screen.ATTRACT)


func test_taking_the_cat_over_during_a_look_is_no_warning() -> void:
	main.tick(DT, false, true)
	_ticks(3.1, false)
	main.set("_cat_bot", CatBot.new(1, &"novice"))
	var guard := 0
	while not main.run.boss.sees() and guard < 600:
		main.tick(DT, false, true)
		guard += 1
	assert_bool(main.run.boss.sees()).is_true()
	assert_bool(main.human_cat).is_false()
	var before := main.run.strikes
	main.tick(DT, true, true)
	assert_bool(main.human_cat).is_true()
	assert_int(main.run.strikes).is_equal(before)
	main.tick(DT, false, true)
	main.tick(DT, true, true)
	assert_int(main.run.strikes).is_equal(before)


func test_one_close_request_asks_and_a_second_one_quits() -> void:
	var at := Time.get_ticks_msec()
	assert_bool(main.close_asked(at)).is_false()
	assert_bool(main.qa_state().quit_asked).is_true()
	assert_bool(_asked_after_a_frame(at + 1500)).is_true()


func test_a_close_request_long_after_the_first_asks_again() -> void:
	assert_bool(main.close_asked(1000)).is_false()
	assert_bool(main.close_asked(1000 + Main.QUIT_WINDOW + 1)).is_false()


func _key(code: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()


## Frames go by between two requests, and Godot sees what the hands do.
func _asked_after_a_frame(at: int) -> bool:
	main._process(0.0)
	return main.close_asked(at)


func test_quick_repeats_of_a_key_godot_never_sees_do_not_quit() -> void:
	var at := Time.get_ticks_msec()
	assert_bool(main.close_asked(at)).is_false()
	for after in [500, 530, 560, 590]:
		assert_bool(_asked_after_a_frame(at + after)).is_false()


func test_quit_keys_held_down_never_quit() -> void:
	for keys: Array in [[KEY_META, KEY_Q], [KEY_ALT, KEY_F4], [KEY_META], [KEY_Q]]:
		for code: Key in keys:
			_key(code, true)
		var start := Time.get_ticks_msec()
		main.close_asked(start)
		var quits := 0
		# A system whose key repeat starts late, then repeats slowly.
		for after in [1900, 2600, 3300, 4000, 4700]:
			quits += int(_asked_after_a_frame(start + after))
		for code: Key in keys:
			_key(code, false)
		assert_int(quits).override_failure_message("held %s quit %d times" % [keys, quits]).is_equal(0)
		main._close_at = -1


func test_quit_keys_let_go_and_pressed_again_quit() -> void:
	for keys: Array in [[KEY_META, KEY_Q], [KEY_ALT, KEY_F4]]:
		main._close_at = -1
		for code: Key in keys:
			_key(code, true)
		var at := Time.get_ticks_msec()
		assert_bool(main.close_asked(at)).is_false()
		main._process(0.0)
		for code: Key in keys:
			_key(code, false)
		main._process(0.0)
		for code: Key in keys:
			_key(code, true)
		var again := _asked_after_a_frame(at + 1500)
		for code: Key in keys:
			_key(code, false)
		assert_bool(again).is_true()


## Cmd (or Alt) kept down while the other key is tapped twice. A Mac keeps the Q going down to
## itself, its menu takes it, and hands over only the Q coming up.
func test_quit_key_tapped_twice_under_a_held_cmd_quits() -> void:
	for keys: Array in [[KEY_META, KEY_Q], [KEY_ALT, KEY_F4]]:
		main._close_at = -1
		_key(keys[0], true)
		var at := Time.get_ticks_msec()
		assert_bool(main.close_asked(at)).is_false()
		main._process(0.0)
		var up := InputEventKey.new()
		up.keycode = keys[1]
		up.pressed = false
		main._input(up)
		var again := _asked_after_a_frame(at + 1000)
		_key(keys[0], false)
		assert_bool(again).override_failure_message("tapped twice: %s" % [keys]).is_true()


## The window's button, the menu and the Dock send no key at all.
func test_a_second_request_without_keys_quits_after_held_keys_are_let_go() -> void:
	_key(KEY_ALT, true)
	var at := Time.get_ticks_msec()
	assert_bool(main.close_asked(at)).is_false()
	assert_bool(_asked_after_a_frame(at + 1000)).is_false()
	_key(KEY_ALT, false)
	assert_bool(_asked_after_a_frame(at + 2000)).is_true()


## A key that something lies on must not make the game impossible to close: key repeat
## starts within two seconds everywhere, so a later request is another press.
func test_a_stuck_key_does_not_keep_the_game_from_closing() -> void:
	_key(KEY_ALT, true)
	var at := Time.get_ticks_msec()
	main.close_asked(at)
	var again := _asked_after_a_frame(at + Main.QUIT_SURELY)
	_key(KEY_ALT, false)
	assert_bool(again).is_true()


const NOWHERE := "user://test_main_no_such_folder/booth.cfg"


func test_the_menu_says_when_the_settings_cannot_be_saved() -> void:
	main.booth_path = NOWHERE
	main.tick(DT, true, true)
	_esc(2.1)
	assert_str(main._menu_view.notice()).is_empty()
	main.operator_input(DT, false, Vector2.RIGHT, false)
	assert_str(main._menu_view.notice()).is_equal("settings not saved")
	# Still said when the menu is opened again.
	main.close_operator_menu()
	main.open_operator_menu()
	assert_str(main._menu_view.notice()).is_equal("settings not saved")
	# Gone once a save works.
	main.booth_path = BOOTH
	main.operator_input(DT, false, Vector2.ZERO, false)
	main.operator_input(DT, false, Vector2.LEFT, false)
	assert_str(main._menu_view.notice()).is_empty()
	main.close_operator_menu()
	# The game goes on.
	var at := main.run.elapsed
	main.tick(DT, true, true)
	assert_float(main.run.elapsed).is_greater(at)


func test_a_save_that_fails_as_the_menu_closes_is_said_next_time() -> void:
	main.booth_path = NOWHERE
	main.open_operator_menu()
	main.close_operator_menu()
	main.open_operator_menu()
	assert_str(main._menu_view.notice()).is_equal("settings not saved")
	main.close_operator_menu()


## A reset that did not reach the disk: the old names would be back after a restart.
func test_the_menu_says_when_the_boards_cannot_be_saved() -> void:
	main.cats.submit("MIA", 2000)
	_esc(2.1)
	assert_str(main._menu_view.notice()).is_empty()
	main.cats.path = "user://test_main_no_such_folder/cats.json"
	main.menu_select(OperatorMenu.Item.RESET)
	main.operator_input(DT, false, Vector2.ZERO, true)
	main.operator_input(DT, false, Vector2.ZERO, false)
	main.operator_input(DT, false, Vector2.ZERO, true)
	assert_str(main._menu_view.notice()).is_equal("boards not saved")
	main.booth_path = NOWHERE
	main.close_operator_menu()
	main.open_operator_menu()
	assert_str(main._menu_view.notice()).is_equal("settings and boards not saved")
	# Gone once a name is saved again.
	main.booth_path = BOOTH
	main.close_operator_menu()
	main.cats.path = CATS
	main.cats.submit("MIA", 2000)
	main.open_operator_menu()
	assert_str(main._menu_view.notice()).is_empty()
	main.close_operator_menu()


func test_press_is_hold_also_waits_through_the_pause_after_a_look() -> void:
	main.booth.toggle_boss = true
	main.call("_apply_booth")
	_boss_ticks(0.1, true)
	_boss_ticks(3.2, false)
	var boss: Boss = main.run.boss
	boss.set("_look_cool", 1.0)
	_boss_ticks(0.1, true)
	_boss_ticks(0.5, false)
	assert_bool(boss.waiting()).is_true()
	_boss_ticks(1.0, false)
	assert_int(boss.phase).is_equal(BossMove.Phase.TURN)


func test_both_cards_name_the_goal_and_the_boss_card_the_bluff() -> void:
	var cards := main.side_cards(1650)
	assert_array(cards[&"boss"]).contains(["HOLD = look", "TAP = bluff", "3 catches / low FUN"])
	assert_array(cards[&"cat"]).contains(["TAP = party", "1650 FUN by 18:00"])
	for side in cards:
		for line: String in cards[side]:
			assert_float(Style.text_width(line)).is_less(96.0)


func _boss_ticks(seconds: float, down: bool) -> void:
	for i in roundi(seconds / DT):
		main.tick(DT, false, down)


## Enter and Space close the menu, and they are the cat's keys too.
func test_the_press_that_closes_the_menu_sets_no_letter() -> void:
	main.flow.name_side = &"cat"
	main.flow.call("_show", BoothFlow.Screen.NAME)
	_ticks(0.2, false)
	main.open_operator_menu()
	main.close_operator_menu()
	_ticks(0.1, true) # the key is still going up
	_ticks(2.0, false)
	assert_int(main.flow.spin.slot).is_equal(0)
	_ticks(0.1, true) # a press of its own counts
	_ticks(2.0, false)
	assert_int(main.flow.spin.slot).is_equal(1)


## With "press = hold" one tap starts a look, so the words must not ask for a hold.
func test_the_words_follow_press_is_hold() -> void:
	assert_array(Main.side_cards(1650)[&"boss"]).contains(["HOLD = look", "TAP = bluff"])
	assert_array(Main.side_cards(1650, true)[&"boss"]).contains(["TAP = look", "TAP TAP = bluff"])
	assert_array(Main.side_cards(1650, true)[&"cat"]).is_equal(Main.side_cards(1650)[&"cat"])
	assert_str(Main.name_help(false)[0]).is_equal("HOLD = spin the letter")
	assert_str(Main.name_help(true)[0]).is_equal("TAP = spin the letter")
	assert_str(Main.name_help(true)[1]).is_equal("TAP again = set")
	main.booth.toggle_boss = true
	main.call("_apply_booth")
	_boss_ticks(0.1, true)
	_boss_ticks(3.2, false)
	assert_str(main.get("_office").look_hint()).is_equal("TAP = LOOK")


## The demo is where most people read how to look.
func test_the_demo_names_the_boss_button_as_it_is_set() -> void:
	main.boss_toggle.enabled = true
	_ticks(9.0, false)
	assert_int(main.screen).is_equal(BoothFlow.Screen.ATTRACT)
	assert_object(main._office).is_not_null()
	assert_str(main._office.look_hint()).is_equal("TAP = LOOK")


func test_a_cat_taken_over_from_the_bot_signs_only_their_own_fun() -> void:
	main.tick(DT, false, true)
	_ticks(3.1, false, true)
	main.run.score = 99000
	main.tick(DT, true, true) # the cat is taken over
	main.run.score += 999
	main.run.strikes = 1 # no spotless bonus to work out
	main.run.elapsed = main.run.tuning.day_length
	main.tick(DT, false, false)
	assert_int(main.screen).is_equal(BoothFlow.Screen.RESULT)
	_ticks(7.0, false)
	assert_int(main.screen).is_equal(BoothFlow.Screen.NAME)
	_ticks(16.0, false)
	var mine: int = main.cats.table.top(1)[0]["score"]
	assert_int(mine).is_between(999, 1100)


func test_a_boss_taken_over_after_a_warning_does_not_sign_the_firing() -> void:
	main.tick(DT, true, false)
	_ticks(3.1, false)
	main.run.strikes = 1
	main.tick(DT, false, true) # the boss is taken over
	main.run.strikes = main.run.tuning.strikes_to_fire
	main.run._finish(&"fired")
	_ticks(5.0, false)
	assert_int(main.screen).is_equal(BoothFlow.Screen.RESULT)
	assert_str(String(main.flow.signer())).is_equal("")


## The press that starts a day only says "me!": no tap, no bluff, no cup, for either side.
func _no_move_yet(what: String) -> void:
	assert_int(main.screen).is_equal(BoothFlow.Screen.PLAY)
	assert_int(main.run.boss.fakes).override_failure_message("%s: a bluff" % what).is_equal(0)
	assert_int(main.run.boss.cups_left).override_failure_message("%s: a cup spent" % what).is_equal(main.run.tuning.cups)
	assert_int(main.run.stats.taps).override_failure_message("%s: a tap" % what).is_equal(0)


func _press_to_hold(on: bool) -> void:
	main.booth.toggle_boss = on
	main.call("_apply_booth")
	_ticks(0.6, false)


func test_the_boss_joining_second_makes_no_move() -> void:
	for mode in [false, true]:
		for held in [0.1, 0.4]:
			main.flow.to_attract()
			_press_to_hold(mode)
			main.tick(DT, true, false)
			_ticks(1.0, false)
			_boss_ticks(held, true)
			_boss_ticks(0.3, false)
			_no_move_yet("press = hold %s, held %s" % [mode, held])


func test_both_pressing_at_once_makes_no_move() -> void:
	for mode in [false, true]:
		for held in [0.1, 0.4]:
			main.flow.to_attract()
			_press_to_hold(mode)
			_ticks(held, true, true)
			_ticks(0.3, false)
			_no_move_yet("press = hold %s, held %s" % [mode, held])


## Alone, and still holding the button when the other side's three seconds run out.
func test_a_joining_button_held_until_the_day_starts_makes_no_move() -> void:
	for mode in [false, true]:
		main.flow.to_attract()
		_press_to_hold(mode)
		_boss_ticks(3.5, true)
		_boss_ticks(0.3, false)
		assert_int(main.run.boss.cups_left).is_equal(main.run.tuning.cups)
		assert_int(main.run.boss.fakes).is_equal(0)
		main.flow.to_attract()
		_press_to_hold(mode)
		_ticks(3.5, true)
		assert_int(main.run.stats.taps).is_equal(0)


func test_the_first_press_after_letting_go_is_the_first_move() -> void:
	for mode in [false, true]:
		main.flow.to_attract()
		_press_to_hold(mode)
		_ticks(0.1, true, true)
		_ticks(0.1, false)
		main.tick(DT, true, true)
		assert_int(main.run.stats.taps).is_equal(1)
		assert_int(main.run.boss.phase).is_equal(BossMove.Phase.HINT)
		_boss_ticks(0.5, not mode) # "press = hold": one press was enough
		assert_int(main.run.boss.phase).is_equal(BossMove.Phase.TURN)


## ?hold in the address: the menu says what the button really does, and can change it.
func test_the_menu_shows_and_changes_press_is_hold_asked_by_the_address() -> void:
	main.queue_free()
	main = auto_free(load("res://scenes/main.tscn").instantiate())
	main.toggle_flag = true
	main.session_path = LOG
	main.cats_path = CATS
	main.bosses_path = BOSSES
	main.booth_path = BOOTH
	add_child(main)
	assert_bool(main.boss_toggle.enabled).is_true()
	main.open_operator_menu()
	assert_str(main._menu.rows()[OperatorMenu.Item.HOLD][1]).is_equal("press = hold")
	main.menu_select(OperatorMenu.Item.VOLUME)
	main.operator_input(DT, false, Vector2.LEFT, false)
	assert_bool(BoothConfig.load_from(BOOTH).toggle_boss).override_failure_message("the address was saved as the operator's choice").is_false()
	main.menu_select(OperatorMenu.Item.HOLD)
	main.operator_input(DT, false, Vector2.ZERO, false)
	main.operator_input(DT, false, Vector2.RIGHT, false)
	assert_str(main._menu.rows()[OperatorMenu.Item.HOLD][1]).is_equal("hold")
	assert_bool(main.boss_toggle.enabled).is_false()
	main.operator_input(DT, false, Vector2.ZERO, false)
	main.operator_input(DT, false, Vector2.RIGHT, false)
	main.close_operator_menu()
	assert_bool(main.boss_toggle.enabled).is_true()
	assert_bool(BoothConfig.load_from(BOOTH).toggle_boss).is_true()


## The lit rows of today's cat board, as it is painted after signing.
func _lit() -> Array:
	var rows := main.cats.table.top(BoothFlow.CAT_ROWS, main.cats.today_start())
	var lit := []
	for i in rows.size():
		if DayBoard.row_color(i + 1, main.get("_mark_place")) == Style.ACCENT_TEXT:
			lit.append(i)
	return lit


func test_only_the_row_just_signed_is_lit() -> void:
	main.flow.name_confirmed.emit(&"cat", "MIA", 3000)
	main.flow.name_confirmed.emit(&"cat", "MIA", 2000)
	assert_array(_lit()).is_equal([1])


func test_after_a_boss_signs_no_cat_row_is_lit() -> void:
	main.flow.name_confirmed.emit(&"cat", "AAA", 3000)
	main.flow.name_confirmed.emit(&"boss", "AAA", 300)
	assert_array(_lit()).is_empty()


## The window on the second monitor draws only when told, and nothing else changes as the boss
## signs: his name stayed off the big screen until the next day began.
func test_the_board_window_is_drawn_again_when_a_name_is_signed() -> void:
	main.board.window_allowed = true
	main.board.screen_count_source = func() -> int: return 2
	main.board.game_screen_source = func() -> int: return 0
	main.board.window_screen_source = func() -> int: return 1
	main.board.refresh()
	for side: StringName in [&"boss", &"cat"]:
		var drawn := main.board.redraws
		main.call("_on_name", side, "REX", 100)
		assert_int(main.board.redraws).is_greater(drawn)


## A frame as a slow browser draws it: 7.5 a second. The day takes max_step of it at most.
const SLOW := 0.133


## The bots counted the whole frame while the day took 0.05 s of it: the bot boss let go after a
## third of the time he meant to hold, so every turn was called off and nobody could be caught.
func test_on_slow_frames_the_bot_boss_still_gets_to_look() -> void:
	main.tick(DT, true, false)
	_ticks(3.1, false)
	for i in 600:
		main.tick(SLOW, false, false)
	assert_int(main.run.boss.looks).is_greater(0)
	assert_int(main.run.boss.called_off).is_equal(0)


func test_on_slow_frames_the_bot_cat_taps_no_faster_by_the_days_clock() -> void:
	main.tick(DT, false, true)
	_ticks(3.1, false)
	for i in 200: # 10 s of the day; the bot taps about five times a second
		main.tick(SLOW, false, false)
	assert_int(main.run.stats.taps).is_between(20, 70)


func test_on_slow_frames_the_demo_day_still_shows_a_look() -> void:
	var seen: Array = []
	while main.flow.screen_time < main.tuning_now().attract_title_time + main.tuning_now().attract_demo_time - 0.2:
		main.tick(SLOW, false, false)
		if main.run != null:
			seen.append(main.run.boss.phase)
	assert_array(seen).contains([BossMove.Phase.LOOK])
