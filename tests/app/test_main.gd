extends GdUnitTestSuite
## The short loop: title → a workday → the timesheet → again, with two buttons.

const DT := 1.0 / 60.0
const LOG := "user://test_main_sessions.csv"
const CATS := "user://test_main_cats.json"
const BOSSES := "user://test_main_bosses.json"

var main: Main


func before_test() -> void:
	for path in [LOG, CATS, BOSSES]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	main = auto_free(load("res://scenes/main.tscn").instantiate())
	main.session_path = LOG
	main.cats_path = CATS
	main.bosses_path = BOSSES
	main.demo = false
	add_child(main)
	main.tick(DT, false, false)


func after_test() -> void:
	for path in [LOG, CATS, BOSSES]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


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
