class_name Controls
extends Object
## Registers the one button from code, so the bindings are readable here
## instead of as serialized events in project.godot. Touch reaches the game as
## the left mouse button (Godot's default touch-to-mouse emulation).

const KEYS: Array[Key] = [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_Z]
const PAD_BUTTONS: Array[JoyButton] = [JOY_BUTTON_A, JOY_BUTTON_B]


## Safe to call more than once: rebuilds the action from scratch.
static func ensure() -> void:
	if InputMap.has_action(&"hold"):
		InputMap.action_erase_events(&"hold")
	else:
		InputMap.add_action(&"hold")
	for key in KEYS:
		var e := InputEventKey.new()
		e.physical_keycode = key
		InputMap.action_add_event(&"hold", e)
	for button in PAD_BUTTONS:
		var b := InputEventJoypadButton.new()
		b.button_index = button
		InputMap.action_add_event(&"hold", b)
	var m := InputEventMouseButton.new()
	m.button_index = MOUSE_BUTTON_LEFT
	InputMap.action_add_event(&"hold", m)


static func held() -> bool:
	return Input.is_action_pressed(&"hold")
