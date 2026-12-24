extends GdUnitTestSuite
## The timesheet names the winner, the players and the quota.

var run: Run


func before_test() -> void:
	run = Run.new(Tuning.new())


func test_the_headline_names_the_winner_and_why() -> void:
	assert_str(ResultTimesheet.headline(run, &"fired")).starts_with("BOSS WINS")
	assert_str(ResultTimesheet.headline(run, &"under_quota")).contains("quota")
	assert_str(ResultTimesheet.headline(run, &"clocked_out")).starts_with("CAT WINS")
	assert_str(ResultTimesheet.headline(run, &"idle")).starts_with("NOBODY")


func test_players_line_says_who_was_the_bot() -> void:
	assert_str(ResultTimesheet.players(&"cat_vs_bot")).is_equal("you (cat) vs bot (boss)")
	assert_str(ResultTimesheet.players(&"boss_vs_bot")).is_equal("you (boss) vs bot (cat)")
	assert_str(ResultTimesheet.players(&"duel")).contains("two players")


func test_the_lines_show_the_quota_and_the_cups() -> void:
	run.score = 900
	run.boss.cups_left = 2
	var text := "\n".join(ResultTimesheet.lines(run))
	assert_str(text).contains("FUN 900 of %d quota" % run.tuning.quota)
	assert_str(text).contains("Cups drunk .... 4 of 6")


func test_painting_every_ending_does_not_fail() -> void:
	var canvas: Node2D = auto_free(Node2D.new())
	add_child(canvas)
	for cause in [&"fired", &"under_quota", &"clocked_out", &"idle"]:
		canvas.draw.connect(func(): ResultTimesheet.paint(canvas, run, cause, true, &"duel"), CONNECT_ONE_SHOT)
		canvas.queue_redraw()
		await get_tree().process_frame


func test_a_day_played_from_the_start_has_no_line_of_its_own() -> void:
	run.score = 900
	assert_str("\n".join(ResultTimesheet.lines(run))).not_contains("Your own FUN")


func test_a_cat_taken_over_is_told_their_own_fun() -> void:
	run.score = 5905
	run.bot_fun = 5368
	assert_array(ResultTimesheet.lines(run)).contains(["Your own FUN .. 537"])


func test_the_longest_sheet_still_ends_above_the_stamp() -> void:
	assert_float(ResultTimesheet.row_step(6)).is_equal(13.0)
	run.score = 5905
	run.bot_fun = 5368
	run.spotless = 537
	var rows := ResultTimesheet.lines(run).size()
	assert_int(rows).is_equal(7)
	# The stamp goes under the last row, and six rows used to end at 134.
	assert_float(56.0 + rows * ResultTimesheet.row_step(rows)).is_less_equal(134.0)
