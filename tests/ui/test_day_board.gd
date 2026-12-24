extends GdUnitTestSuite
## The boss of the day line reads the minutes left back as the hour of the firing.


func test_minutes_left_become_the_hour_of_the_firing() -> void:
	assert_str(DayBoard.boss_line({"name": "REX", "score": 380})).is_equal("REX fired the cat at 11:40")


func test_no_firing_today_says_so() -> void:
	assert_str(DayBoard.boss_line({})).is_equal("fire the cat to sign here")


## A bot may just have fired a cat or made the quota, and bots do not sign: an empty board
## must not say that nobody did it.
func test_an_empty_board_says_how_to_get_on_it() -> void:
	for line in [DayBoard.boss_line({}), DayBoard.NO_CATS]:
		assert_str(line).contains("to sign here")
		assert_float(Style.text_width(line)).is_less(140.0)
