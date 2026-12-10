class_name Controls
extends Object
## Registers the two buttons from code, so the bindings are readable here
## instead of as serialized events in project.godot. Each button sits under
## its character: the boss on the left, the cat on the right. The mouse and
## touch go by screen half; Main handles those.

const BOSS_KEYS: Array[Key] = [KEY_Z, KEY_A, KEY_LEFT, KEY_SHIFT]
const CAT_KEYS: Array[Key] = [KEY_M, KEY_L, KEY_RIGHT, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]
const PAD_BUTTONS: Array[JoyButton] = [JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_X, JOY_BUTTON_Y]
## The first gamepad is the boss, the second the cat.
const BOSS_PAD := 0
const CAT_PAD := 1


## Safe to call more than once: rebuilds the actions from scratch.
static func ensure() -> void:
	_build(&"boss", BOSS_KEYS, BOSS_PAD)
	_build(&"cat", CAT_KEYS, CAT_PAD)


static func cat_held() -> bool:
	return Input.is_action_pressed(&"cat")


static func boss_held() -> bool:
	return Input.is_action_pressed(&"boss")


static func _build(action: StringName, keys: Array[Key], pad: int) -> void:
	if InputMap.has_action(action):
		InputMap.action_erase_events(action)
	else:
		InputMap.add_action(action)
	for key in keys:
		var e := InputEventKey.new()
		e.physical_keycode = key
		InputMap.action_add_event(action, e)
	for button in PAD_BUTTONS:
		var b := InputEventJoypadButton.new()
		b.button_index = button
		b.device = pad
		InputMap.action_add_event(action, b)
