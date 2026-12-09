extends GdUnitTestSuite
## One button: space, enter, Z, gamepad A/B and the left mouse button (touch arrives as the mouse).


func before_test() -> void:
	Controls.ensure()


func _has_key(key: Key) -> bool:
	for e in InputMap.action_get_events(&"hold"):
		if e is InputEventKey and e.physical_keycode == key:
			return true
	return false


func test_hold_keys() -> void:
	for key in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_Z]:
		assert_bool(_has_key(key)).override_failure_message(str(key)).is_true()


func test_gamepad_a_and_b_and_the_mouse_hold() -> void:
	var pad: Array = []
	var mouse := false
	for e in InputMap.action_get_events(&"hold"):
		if e is InputEventJoypadButton:
			pad.append(e.button_index)
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
			mouse = true
	assert_array(pad).contains([JOY_BUTTON_A, JOY_BUTTON_B])
	assert_bool(mouse).is_true()


func test_ensure_twice_does_not_duplicate_events() -> void:
	var before := InputMap.action_get_events(&"hold").size()
	Controls.ensure()
	assert_int(InputMap.action_get_events(&"hold").size()).is_equal(before)
