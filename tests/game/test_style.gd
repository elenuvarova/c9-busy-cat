extends GdUnitTestSuite


func test_every_whiteboard_word_fits_the_board() -> void:
	for word in Gags.BOARD:
		var size := Style.fit_size(word, Office.BOARD.size.x - 4)
		assert_float(Style.small().get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x).is_less_equal(Office.BOARD.size.x - 4)


func test_a_short_word_keeps_the_body_size() -> void:
	assert_int(Style.fit_size("KPIs", 40.0)).is_equal(Style.TEXT_SIZE)
