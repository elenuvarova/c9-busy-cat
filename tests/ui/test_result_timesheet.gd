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
