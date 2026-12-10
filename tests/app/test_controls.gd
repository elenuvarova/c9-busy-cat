extends GdUnitTestSuite
## Two buttons, each under its character: the boss on the left, the cat on the right.


func before_test() -> void:
	Controls.ensure()


func _keys(action: StringName) -> Array:
	var out: Array = []
	for e in InputMap.action_get_events(action):
		if e is InputEventKey:
			out.append(e.physical_keycode)
	return out


func _pads(action: StringName) -> Array:
	var out: Array = []
	for e in InputMap.action_get_events(action):
		if e is InputEventJoypadButton:
			out.append(e.device)
	return out


func test_boss_keys_are_on_the_left() -> void:
	assert_array(_keys(&"boss")).contains([KEY_Z, KEY_A, KEY_LEFT])


func test_cat_keys_are_on_the_right() -> void:
	assert_array(_keys(&"cat")).contains([KEY_M, KEY_L, KEY_RIGHT])


func test_no_key_belongs_to_both() -> void:
	for key in _keys(&"boss"):
		assert_array(_keys(&"cat")).not_contains([key])


func test_the_first_gamepad_is_the_boss_and_the_second_the_cat() -> void:
	for device in _pads(&"boss"):
		assert_int(device).is_equal(Controls.BOSS_PAD)
	for device in _pads(&"cat"):
		assert_int(device).is_equal(Controls.CAT_PAD)
	assert_array(_pads(&"cat")).is_not_empty()


func test_ensure_twice_does_not_duplicate_events() -> void:
	var before := InputMap.action_get_events(&"cat").size()
	Controls.ensure()
	assert_int(InputMap.action_get_events(&"cat").size()).is_equal(before)
