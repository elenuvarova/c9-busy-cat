extends GdUnitTestSuite
## Operator menu: arrows choose and change, held arrows step once, reset needs
## a second press, close closes. (Adapted from Quack.)


func _menu() -> OperatorMenu:
	return OperatorMenu.new(BoothConfig.new(), 2)


func test_up_from_the_top_wraps_to_close() -> void:
	var m := _menu()
	m.tick(Vector2.UP, false)
	assert_int(m.selected).is_equal(OperatorMenu.Item.CLOSE)
	m.tick(Vector2.ZERO, false)
	m.tick(Vector2.DOWN, false)
	assert_int(m.selected).is_equal(OperatorMenu.Item.HOLD)


func test_holding_an_arrow_steps_once() -> void:
	var m := _menu()
	for i in 10:
		m.tick(Vector2.DOWN, false)
	assert_int(m.selected).is_equal(OperatorMenu.Item.DAY)


func test_left_and_right_change_the_selected_setting() -> void:
	var m := _menu()
	assert_str(String(m.tick(Vector2.RIGHT, false))).is_equal("changed")
	assert_bool(m.config.toggle_boss).is_true()
	m.selected = OperatorMenu.Item.DAY
	m.tick(Vector2.ZERO, false)
	m.tick(Vector2.LEFT, false)
	assert_float(m.config.day_length).is_equal(45.0)


func test_reset_needs_a_second_press_and_moving_away_disarms() -> void:
	var m := _menu()
	m.selected = OperatorMenu.Item.RESET
	assert_str(String(m.tick(Vector2.ZERO, true))).is_equal("")
	assert_bool(m.reset_armed).is_true()
	m.tick(Vector2.ZERO, false)
	assert_str(String(m.tick(Vector2.ZERO, true))).is_equal("reset")
	m.tick(Vector2.ZERO, false)
	m.tick(Vector2.ZERO, true)
	m.tick(Vector2.DOWN, false)
	assert_bool(m.reset_armed).is_false()


func test_close_item_closes() -> void:
	var m := _menu()
	m.selected = OperatorMenu.Item.CLOSE
	assert_str(String(m.tick(Vector2.ZERO, true))).is_equal("close")


func test_every_item_has_a_row() -> void:
	assert_int(_menu().rows().size()).is_equal(OperatorMenu.Item.size())


func test_hidden_items_are_skipped_and_not_shown() -> void:
	var m := _menu()
	m.hidden = [OperatorMenu.Item.SCREEN, OperatorMenu.Item.FULLSCREEN]
	m.selected = OperatorMenu.Item.SHAKE
	m.tick(Vector2.DOWN, false)
	assert_int(m.selected).is_equal(OperatorMenu.Item.RESET)
	assert_int(m.shown().size()).is_equal(OperatorMenu.Item.size() - 2)


func test_a_select_key_down_when_the_menu_opens_selects_nothing() -> void:
	var m := _menu()
	m.ignore_held()
	assert_str(String(m.tick(Vector2.ZERO, true))).is_equal("")
	assert_bool(m.config.toggle_boss).is_false()


func test_volume_steps_by_tenths_and_music_toggles() -> void:
	var m := _menu()
	m.selected = OperatorMenu.Item.VOLUME
	m.tick(Vector2.RIGHT, false)
	assert_float(m.config.volume).is_equal_approx(0.9, 0.001)
	m.selected = OperatorMenu.Item.MUSIC
	m.tick(Vector2.ZERO, false)
	m.tick(Vector2.ZERO, true)
	assert_bool(m.config.music).is_false()


func test_a_screen_that_was_unplugged_says_so() -> void:
	var m := OperatorMenu.new(BoothConfig.new(), 1)
	m.config.screen = 1
	assert_str(m.rows()[OperatorMenu.Item.SCREEN][1]).is_equal("screen 2 (not connected)")
	m.screen_count = 2
	assert_str(m.rows()[OperatorMenu.Item.SCREEN][1]).is_equal("screen 2 of 2")


func test_the_build_line_names_the_commit_or_says_it_is_not_an_export() -> void:
	assert_str(OperatorMenu.build_label("17c257a 2026-12-22\n")).is_equal("build 17c257a 2026-12-22")
	assert_str(OperatorMenu.build_label("")).is_equal("not an exported build")
