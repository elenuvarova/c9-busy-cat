extends GdUnitTestSuite
## The boss of the day line reads the minutes left back as the hour of the firing.


func test_minutes_left_become_the_hour_of_the_firing() -> void:
	assert_str(DayBoard.boss_line({"name": "REX", "score": 380})).is_equal("REX fired the cat at 11:40")


func test_no_firing_today_says_so() -> void:
	assert_str(DayBoard.boss_line({})).is_equal("nobody fired yet")
