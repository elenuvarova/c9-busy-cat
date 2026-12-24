extends GdUnitTestSuite
## Two buttons, each under its character: the boss on the left, the cat on the right.


func before_test() -> void:
	Controls.forget_pads()
	Controls.ensure([])


func after_test() -> void:
	Controls.forget_pads()
	Controls.ensure([])


func _keys(action: StringName) -> Array:
	var out: Array = []
	for e in InputMap.action_get_events(action):
		if e is InputEventKey and e.physical_keycode != KEY_NONE:
			out.append(e.physical_keycode)
	return out


func test_boss_keys_are_on_the_left() -> void:
	assert_array(_keys(&"boss")).contains([KEY_Z, KEY_A, KEY_LEFT])


func test_cat_keys_are_on_the_right() -> void:
	assert_array(_keys(&"cat")).contains([KEY_M, KEY_L, KEY_RIGHT])


func test_no_key_belongs_to_both() -> void:
	for key in _keys(&"boss"):
		assert_array(_keys(&"cat")).not_contains([key])


func test_ensure_twice_does_not_duplicate_events() -> void:
	var before := InputMap.action_get_events(&"cat").size()
	Controls.ensure([])
	assert_int(InputMap.action_get_events(&"cat").size()).is_equal(before)


func _pad(device: int, button: JoyButton, pressed: bool) -> InputEventJoypadButton:
	var e := InputEventJoypadButton.new()
	e.device = device
	e.button_index = button
	e.pressed = pressed
	return e


func _key(code: Key, pressed: bool) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.keycode = code
	e.pressed = pressed
	return e


## The key in this place that has this letter on it.
func _marked(place: Key, letter: Key, pressed: bool) -> InputEventKey:
	var e := _key(place, pressed)
	e.keycode = letter
	return e


## The hints say "press Z" and "press M". On a Belgian or French keyboard those letters lie where a
## US one has W and the semicolon, on a German one Z lies at Y: the marked key has to work too.
func test_the_letters_in_the_hints_work_on_other_keyboards() -> void:
	for k in [[KEY_W, KEY_Z, &"boss"], [KEY_Q, KEY_A, &"boss"], [KEY_SEMICOLON, KEY_M, &"cat"], [KEY_Y, KEY_Z, &"boss"]]:
		var other: StringName = &"cat" if k[2] == &"boss" else &"boss"
		_send(_marked(k[0], k[1], true))
		assert_bool(Controls.held(k[2], 1000)).is_true()
		assert_bool(Controls.held(other, 1000)).is_false()
		await _two_frames()
		assert_bool(Controls.held(k[2], 1000 + Controls.STUCK_MSEC)).is_false() # a bag on that key
		_send(_marked(k[0], k[1], false))
		await _two_frames()
		assert_bool(Controls.held(k[2], 20000)).is_false()


## The places stay as they were, whatever is printed on them.
func test_the_places_under_the_hands_work_on_other_keyboards() -> void:
	for k in [[KEY_Z, KEY_W, &"boss"], [KEY_A, KEY_Q, &"boss"], [KEY_M, KEY_COMMA, &"cat"]]:
		_send(_marked(k[0], k[1], true))
		assert_bool(Controls.held(k[2], 1000)).is_true()
		_send(_marked(k[0], k[1], false))
		await _two_frames()
		Controls.held(k[2], 1100)


## Which sides a pad's button plays.
func _sides_of(device: int, button: JoyButton) -> Array:
	var out: Array = []
	for side in [&"boss", &"cat"]:
		if InputMap.event_is_action(_pad(device, button, true), side):
			out.append(side)
	return out


const ANY: Array[JoyButton] = [
	JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_X, JOY_BUTTON_Y, JOY_BUTTON_START,
	JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_DOWN]


func test_with_two_gamepads_every_button_of_the_first_is_the_boss_and_of_the_second_the_cat() -> void:
	# Whichever input the big booth button is wired to.
	Controls.ensure([0, 1])
	for button in ANY:
		assert_array(_sides_of(0, button)).override_failure_message("pad 0, button %d" % button).is_equal([&"boss"])
		assert_array(_sides_of(1, button)).override_failure_message("pad 1, button %d" % button).is_equal([&"cat"])


func test_gamepads_need_not_be_devices_0_and_1() -> void:
	Controls.ensure([2, 5])
	assert_array(_sides_of(2, JOY_BUTTON_A)).is_equal([&"boss"])
	assert_array(_sides_of(5, JOY_BUTTON_A)).is_equal([&"cat"])


func test_an_odd_device_among_the_pads_leaves_both_sides_playable() -> void:
	# A headset or an encoder that calls itself gamepad 0: the two real pads
	# still cover both sides.
	Controls.ensure([0, 1, 2])
	assert_array(_sides_of(1, JOY_BUTTON_A) + _sides_of(2, JOY_BUTTON_A)).contains([&"boss", &"cat"])


func test_one_gamepad_plays_both_sides_by_hand() -> void:
	Controls.ensure([0])
	for button: JoyButton in [JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_LEFT_SHOULDER]:
		assert_array(_sides_of(0, button)).override_failure_message("left hand %d" % button).is_equal([&"boss"])
	for button: JoyButton in [JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_X, JOY_BUTTON_Y, JOY_BUTTON_RIGHT_SHOULDER, JOY_BUTTON_START]:
		assert_array(_sides_of(0, button)).override_failure_message("right hand %d" % button).is_equal([&"cat"])


func test_a_pad_that_drops_out_and_comes_back_keeps_its_side() -> void:
	Controls.ensure([0, 1])
	Controls.ensure([1]) # the boss's cable comes loose
	assert_array(_sides_of(1, JOY_BUTTON_A)).is_equal([&"cat"])
	Controls.ensure([0, 1])
	assert_array(_sides_of(0, JOY_BUTTON_A)).is_equal([&"boss"])
	Controls.ensure([0]) # now the cat's
	assert_array(_sides_of(0, JOY_BUTTON_A)).is_equal([&"boss"])


func test_a_second_pad_plugged_in_takes_the_cat() -> void:
	Controls.ensure([0])
	Controls.ensure([0, 1])
	assert_array(_sides_of(0, JOY_BUTTON_A)).is_equal([&"boss"])
	assert_array(_sides_of(1, JOY_BUTTON_A)).is_equal([&"cat"])


func _send(e: InputEvent) -> void:
	Input.parse_input_event(e)
	Input.flush_buffered_events()


func _two_frames() -> void:
	await get_tree().process_frame
	await get_tree().process_frame


func test_a_button_held_down_all_day_does_not_block_the_side() -> void:
	# The boss's pad lies face down on the table.
	Controls.ensure([0, 1])
	_send(_pad(0, JOY_BUTTON_LEFT_SHOULDER, true))
	await _two_frames()
	assert_bool(Controls.held(&"boss", 1000)).is_true()
	assert_bool(Controls.held(&"boss", 1000 + Controls.STUCK_MSEC)).is_false()
	_send(_key(KEY_Z, true)) # somebody plays the boss by keyboard
	assert_bool(Controls.held(&"boss", 20000)).is_true()
	_send(_key(KEY_Z, false))
	await _two_frames()
	assert_bool(Controls.held(&"boss", 20100)).is_false()
	_send(_pad(0, JOY_BUTTON_LEFT_SHOULDER, false))
	Controls.held(&"boss", 20200)
	_send(_pad(0, JOY_BUTTON_LEFT_SHOULDER, true)) # picked up again
	assert_bool(Controls.held(&"boss", 20300)).is_true()
	_send(_pad(0, JOY_BUTTON_LEFT_SHOULDER, false))
	Controls.held(&"boss", 20400)


func test_the_longest_useful_hold_is_never_taken_for_a_stuck_button() -> void:
	var t := Tuning.new()
	assert_float(Controls.STUCK_MSEC / 1000.0).is_greater(t.return_time + t.look_cooldown + t.hint_time + t.turn_time + t.look_max)
	assert_float(Controls.STUCK_MSEC / 1000.0).is_greater(t.name_step * NameSpin.LETTERS.length())


func test_a_pad_pulled_out_with_its_button_down_lets_go() -> void:
	Controls.ensure([0, 1])
	_send(_pad(0, JOY_BUTTON_A, true))
	await _two_frames()
	assert_bool(Input.is_action_pressed(&"boss")).is_true()
	Controls.ensure([1])
	assert_bool(Input.is_action_pressed(&"boss")).is_false()
	_send(_pad(0, JOY_BUTTON_A, false))


func test_losing_focus_keeps_what_a_gamepad_holds() -> void:
	Controls.ensure([0, 1])
	_send(_pad(0, JOY_BUTTON_A, true))
	_send(_key(KEY_M, true))
	Controls.release_keys()
	assert_bool(Controls.held(&"boss")).is_true()
	assert_bool(Input.is_action_pressed(&"cat")).is_false()
	_send(_pad(0, JOY_BUTTON_A, false))
	_send(_key(KEY_M, false))
	Controls.held(&"boss")


## A pad plugged in, or a loose cable, in the middle of a day.
func test_a_pad_that_comes_or_goes_does_not_let_go_of_the_keys() -> void:
	_send(_key(KEY_Z, true))
	_send(_marked(KEY_SEMICOLON, KEY_M, true)) # M on a French keyboard
	for pads in [[0], [0, 1], []]:
		Controls.ensure(pads, 1000)
		await _two_frames()
		assert_bool(Controls.held(&"boss", 1000)).is_true()
		assert_bool(Controls.held(&"cat", 1000)).is_true()
	_send(_key(KEY_Z, false))
	_send(_marked(KEY_SEMICOLON, KEY_M, false))
	await _two_frames()
	assert_bool(Controls.held(&"boss", 1100)).is_false()
	assert_bool(Controls.held(&"cat", 1100)).is_false()


func test_a_pad_pulled_out_while_a_key_is_held_leaves_only_the_key() -> void:
	Controls.ensure([0, 1])
	_send(_key(KEY_Z, true))
	_send(_pad(0, JOY_BUTTON_A, true))
	Controls.ensure([1], 1000)
	await _two_frames()
	assert_bool(Controls.held(&"boss", 1000)).is_true()
	_send(_key(KEY_Z, false))
	await _two_frames()
	assert_bool(Controls.held(&"boss", 1100)).is_false()
	_send(_pad(0, JOY_BUTTON_A, false))


func test_a_pad_that_comes_or_goes_does_not_let_go_of_another_pads_button() -> void:
	Controls.ensure([0])
	_send(_pad(0, JOY_BUTTON_LEFT_SHOULDER, true))
	for pads in [[0, 1], [0]]:
		Controls.ensure(pads, 1000)
		await _two_frames()
		assert_bool(Controls.held(&"boss", 1000)).is_true()
		assert_bool(Controls.held(&"cat", 1000)).is_false()
	_send(_pad(0, JOY_BUTTON_LEFT_SHOULDER, false))
	await _two_frames()
	assert_bool(Controls.held(&"boss", 1100)).is_false()


func test_a_pad_that_comes_does_not_let_go_of_another_pads_trigger() -> void:
	Controls.ensure([0])
	_send(_pull(0, JOY_AXIS_TRIGGER_LEFT, 1.0))
	Controls.ensure([0, 1], 1000)
	await _two_frames()
	assert_bool(Controls.held(&"boss", 1000)).is_true()
	_send(_pull(0, JOY_AXIS_TRIGGER_LEFT, 0.0))
	await _two_frames()
	assert_bool(Controls.held(&"boss", 1100)).is_false()


## The shared pad goes to the boss when a second one comes: the cat's finger on it is no boss.
func test_the_cats_finger_on_a_shared_pad_does_not_become_the_bosss() -> void:
	Controls.ensure([0])
	_send(_pad(0, JOY_BUTTON_A, true))
	Controls.ensure([0, 1], 1000)
	await _two_frames()
	assert_bool(Input.is_action_pressed(&"boss")).is_false()
	_send(_pad(0, JOY_BUTTON_A, false))


func test_a_pad_that_comes_does_not_press_a_key_something_lies_on() -> void:
	Controls.ensure([])
	_send(_key(KEY_Z, true))
	await _two_frames()
	Controls.held(&"boss", 1000)
	var now := 1000 + Controls.STUCK_MSEC
	assert_bool(Controls.held(&"boss", now)).is_false()
	Controls.ensure([0], now)
	assert_bool(Controls.held(&"boss", now)).is_false()
	_send(_key(KEY_Z, false))
	Controls.held(&"boss", now)


func _pull(device: int, axis: JoyAxis, value: float) -> InputEventJoypadMotion:
	var e := InputEventJoypadMotion.new()
	e.device = device
	e.axis = axis
	e.axis_value = value
	return e


## Which sides have a pad whose button plays them.
func _played(pads: Array) -> Array:
	var out: Array = []
	for pad in pads:
		for side in _sides_of(pad, JOY_BUTTON_A):
			if side not in out:
				out.append(side)
	return out


const BOTH: Array = [&"boss", &"cat"]


## After a cable comes out a pad may be given a new number; two pads must still be two sides.
func test_two_pads_always_cover_both_sides_however_they_come_back() -> void:
	for back: Array in [[[0, 2]], [[2, 0]], [[1, 2]], [[2, 1]], [[2, 3]], [[3, 2]], [[1, 0]], [[0], [0, 2]], [[1], [1, 2]], [[2], [2, 3]]]:
		Controls.forget_pads()
		Controls.ensure([0, 1])
		Controls.ensure([])
		for pads in back:
			Controls.ensure(pads)
		assert_array(_played(back[-1])).override_failure_message("back as %s: %s" % [back, _played(back[-1])]).contains_exactly_in_any_order(BOTH)


## One pad stays in; the other comes back under a new number: the one that stayed keeps its side.
func test_a_pad_that_comes_back_under_a_new_number_takes_the_side_left_empty() -> void:
	for row in [[0, &"boss", [2, 0]], [1, &"cat", [1, 2]]]:
		Controls.forget_pads()
		Controls.ensure([0, 1])
		Controls.ensure([row[0]])
		Controls.ensure(row[2])
		assert_array(_sides_of(row[0], JOY_BUTTON_A)).is_equal([row[1]])
		assert_array(_played(row[2])).contains_exactly_in_any_order(BOTH)


func test_a_third_device_covers_a_side_whose_pad_is_gone() -> void:
	Controls.ensure([0, 1, 2])
	Controls.ensure([0, 2])
	assert_array(_played([0, 2])).contains_exactly_in_any_order(BOTH)


## Which side each hand of a pad plays: [D-pad, A].
func _hands(pad: int) -> Array:
	return [_sides_of(pad, JOY_BUTTON_DPAD_LEFT), _sides_of(pad, JOY_BUTTON_A)]


## The one pad two people share loses its cable and comes back under another number, or another
## pad is plugged in instead of it: they still share it.
func test_a_shared_pad_is_still_shared_after_it_comes_back() -> void:
	for back: Array in [[1, "one"], [1, "other"], [0, "other"]]:
		Controls.forget_pads()
		Controls.ensure([0], 0, {0: "one"})
		Controls.ensure([])
		Controls.ensure([back[0]], 0, {back[0]: back[1]})
		assert_array(_hands(back[0])).override_failure_message("back as %s: %s" % [back, _hands(back[0])]).is_equal([[&"boss"], [&"cat"]])
		assert_bool(Controls.shared_pad()).is_true()


## Both cables come out and the numbers come back exchanged: each pad is known by what it is.
func test_two_pads_that_come_back_with_exchanged_numbers_keep_their_sides() -> void:
	for back: Array in [[[0], [0, 1]], [[1], [0, 1]], [[0, 1]]]:
		Controls.forget_pads()
		Controls.ensure([0, 1], 0, {0: "left", 1: "right"})
		Controls.ensure([])
		for pads: Array in back:
			Controls.ensure(pads, 0, {0: "right", 1: "left"})
		assert_array(_sides_of(0, JOY_BUTTON_A)).override_failure_message("0 after %s" % [back]).is_equal([&"cat"])
		assert_array(_sides_of(1, JOY_BUTTON_A)).override_failure_message("1 after %s" % [back]).is_equal([&"boss"])


## The boss's pad breaks and a new one gets its number: the new one is the boss.
func test_a_new_pad_in_the_place_of_a_broken_one_takes_its_side() -> void:
	Controls.ensure([0, 1], 0, {0: "left", 1: "right"})
	Controls.ensure([1])
	Controls.ensure([0, 1], 0, {0: "new"})
	assert_array(_sides_of(0, JOY_BUTTON_A)).is_equal([&"boss"])
	assert_array(_sides_of(1, JOY_BUTTON_A)).is_equal([&"cat"])
