extends GdUnitTestSuite
## The day's numbers for the timesheet, and the verdict stamped on it.

var tuning: Tuning


func before_test() -> void:
	tuning = Tuning.new()


func test_half_a_day_held_is_four_and_a_half_hours_each() -> void:
	var stats := DayStats.new()
	stats.play_time = 40.5
	assert_int(stats.played_minutes(81.0)).is_equal(270)
	assert_int(stats.worked_minutes(81.0)).is_equal(270)


func test_a_fresh_day_has_no_closest_call() -> void:
	assert_float(DayStats.new().best_tell_left).is_equal(-1.0)


func test_verdict_boundaries_follow_the_quota() -> void:
	tuning.quota = 1000
	var c := &"clocked_out"
	assert_str(DayStats.verdict(499, c, 0, tuning)).is_equal("Model employee. HR is concerned.")
	assert_str(DayStats.verdict(500, c, 0, tuning)).is_equal("Quiet quitter")
	assert_str(DayStats.verdict(999, c, 0, tuning)).is_equal("Quiet quitter")
	assert_str(DayStats.verdict(1000, c, 0, tuning)).is_equal("Senior Slacker")
	assert_str(DayStats.verdict(1299, c, 0, tuning)).is_equal("Senior Slacker")
	assert_str(DayStats.verdict(1300, c, 0, tuning)).is_equal("Vice President of Naps")
	assert_str(DayStats.verdict(1600, c, 0, tuning)).is_equal("PROMOTED to Chief Fun Officer")


func test_reaching_the_quota_is_exactly_where_the_cat_wins() -> void:
	assert_str(DayStats.verdict(tuning.quota - 1, &"under_quota", 0, tuning)).is_equal("Quiet quitter")
	assert_str(DayStats.verdict(tuning.quota, &"clocked_out", 0, tuning)).is_equal("Senior Slacker")


func test_fired_before_lunch_is_a_record() -> void:
	assert_str(DayStats.verdict(900, &"fired", 11, tuning)).is_equal("FIRED BEFORE LUNCH. A record.")


func test_fired_after_lunch_gives_a_reason() -> void:
	assert_str(DayStats.verdict(900, &"fired", 12, tuning)).is_equal('FIRED. Reason: "cat."')


func test_no_warnings_adds_ten_percent() -> void:
	assert_int(DayStats.spotless_bonus(1000, 0, tuning)).is_equal(100)
	assert_int(DayStats.spotless_bonus(1000, 1, tuning)).is_equal(0)
	assert_int(DayStats.spotless_bonus(0, 0, tuning)).is_equal(0)


func test_a_cat_fired_early_worked_only_until_he_was_fired() -> void:
	var stats := DayStats.new()
	stats.play_time = 1.0
	# 60 s day, fired 2 s in (09:18): 18 minutes at the desk, 9 of them playing.
	assert_int(stats.played_minutes(60.0)).is_equal(9)
	assert_int(stats.worked_minutes(60.0, 2.0)).is_equal(9)
	assert_int(stats.worked_minutes(60.0)).is_equal(531)
