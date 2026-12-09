extends GdUnitTestSuite
## The short loop: title → a workday → the timesheet → again.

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


func _ticks(seconds: float, held: bool) -> void:
	var t := 0.0
	while t < seconds:
		main.tick(DT, held)
		t += DT


func test_starts_on_the_title() -> void:
	assert_int(main.screen).is_equal(Main.Screen.TITLE)
	assert_object(main.run).is_null()


func test_a_press_starts_a_workday() -> void:
	main.tick(DT, true)
	assert_int(main.screen).is_equal(Main.Screen.PLAY)
	assert_object(main.run).is_not_null()


func test_the_end_of_the_day_shows_the_timesheet_and_logs_it() -> void:
	main.tick(DT, true)
	_ticks(25.0, false) # walk away: the run ends as idle
	assert_int(main.screen).is_equal(Main.Screen.SCORE)
	var lines := FileAccess.get_file_as_string(LOG).strip_edges().split("\n")
	assert_int(lines.size()).is_equal(2)
	assert_str(lines[1]).contains(",idle,")


func test_a_held_button_does_not_skip_the_timesheet() -> void:
	main.tick(DT, true)
	_ticks(90.0, true) # a backpack on the button: fired
	assert_int(main.screen).is_equal(Main.Screen.SCORE)
	_ticks(5.0, true)
	assert_int(main.screen).is_equal(Main.Screen.SCORE)


func test_release_then_press_starts_a_fresh_day() -> void:
	main.tick(DT, true)
	var first := main.run
	_ticks(25.0, false)
	_ticks(1.5, false)
	main.tick(DT, true)
	assert_int(main.screen).is_equal(Main.Screen.PLAY)
	assert_object(main.run).is_not_same(first)
	assert_float(main.run.elapsed).is_less(0.1)
