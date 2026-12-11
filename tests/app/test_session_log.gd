extends GdUnitTestSuite
## One CSV line per run, for tuning from real play.

const PATH := "user://test_sessions.csv"


func before_test() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))


func after_test() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))


func test_row_lists_the_run() -> void:
	var run := Run.new(Tuning.new())
	run.elapsed = 63.456
	run.score = 840
	run.strikes = 2
	run.stats.close_calls = 4
	run.stats.top_tier = 3
	run.winner = &"boss"
	run.stats.taps = 210
	var row := SessionLog.format_row(1765180800, run, &"fired", &"duel")
	assert_str(row).is_equal("1765180800,63.5,840,fired,2,4,3,duel,boss,0,210")


func test_first_append_writes_the_header() -> void:
	SessionLog.append(PATH, "1,2.0,3,idle,0,0,0")
	SessionLog.append(PATH, "4,81.0,6,clocked_out,1,2,3")
	var lines := FileAccess.get_file_as_string(PATH).strip_edges().split("\n")
	assert_array(Array(lines)).is_equal([SessionLog.HEADER, "1,2.0,3,idle,0,0,0", "4,81.0,6,clocked_out,1,2,3"])
