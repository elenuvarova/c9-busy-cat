extends GdUnitTestSuite
## The short loop: title → a workday → the timesheet → again, with two buttons.

const DT := 1.0 / 60.0
const LOG := "user://test_main_sessions.csv"

var main: Main


func before_test() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(LOG))
	main = auto_free(load("res://scenes/main.tscn").instantiate())
	main.session_path = LOG
	main.demo = false
	add_child(main)


func after_test() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(LOG))


func _ticks(seconds: float, cat: bool, boss := false) -> void:
	var t := 0.0
	while t < seconds:
		main.tick(DT, cat, boss)
		t += DT


func test_starts_on_the_title() -> void:
	assert_int(main.screen).is_equal(Main.Screen.TITLE)
	assert_object(main.run).is_null()


func test_the_cat_button_starts_a_day_as_the_cat() -> void:
	main.tick(DT, true, false)
	_ticks(3.1, false)
	assert_int(main.screen).is_equal(Main.Screen.PLAY)
	assert_bool(main.human_cat).is_true()
	assert_bool(main.human_boss).is_false()


func test_the_boss_button_starts_a_day_as_the_boss() -> void:
	main.tick(DT, false, true)
	_ticks(3.1, false)
	assert_int(main.screen).is_equal(Main.Screen.PLAY)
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


func test_the_end_of_the_day_shows_the_timesheet_and_logs_it() -> void:
	main.tick(DT, true, true)
	_ticks(25.0, false) # both walk away: the run ends as idle
	assert_int(main.screen).is_equal(Main.Screen.SCORE)
	var lines := FileAccess.get_file_as_string(LOG).strip_edges().split("\n")
	assert_int(lines.size()).is_equal(2)
	assert_str(lines[1]).contains(",idle,")


func test_a_held_button_does_not_skip_the_timesheet() -> void:
	main.tick(DT, true, false)
	_ticks(3.1, false)
	_ticks(70.0, true) # a backpack on the cat's button: the day runs out
	assert_int(main.screen).is_equal(Main.Screen.SCORE)
	_ticks(5.0, true)
	assert_int(main.screen).is_equal(Main.Screen.SCORE)


func test_release_then_press_starts_a_fresh_day() -> void:
	main.tick(DT, true, true)
	var first := main.run
	_ticks(26.5, false)
	main.tick(DT, true, false)
	assert_int(main.screen).is_equal(Main.Screen.PLAY)
	assert_object(main.run).is_not_same(first)
	assert_float(main.run.elapsed).is_less(0.1)


func test_a_lone_press_waits_for_a_second_player() -> void:
	main.tick(DT, true, false)
	assert_int(main.screen).is_equal(Main.Screen.JOIN)
	_ticks(1.0, false)
	main.tick(DT, false, true)
	assert_int(main.screen).is_equal(Main.Screen.PLAY)
	assert_str(String(main.mode())).is_equal("duel")


func test_with_no_second_player_a_bot_takes_the_other_side() -> void:
	main.tick(DT, false, true)
	_ticks(3.1, false)
	assert_int(main.screen).is_equal(Main.Screen.PLAY)
	assert_str(String(main.mode())).is_equal("boss_vs_bot")


func test_the_log_records_the_mode_and_winner() -> void:
	main.tick(DT, true, false)
	_ticks(3.1, false)
	_ticks(70.0, true)
	var lines := FileAccess.get_file_as_string(LOG).strip_edges().split("\n")
	assert_str(lines[1]).contains(",cat_vs_bot,")
