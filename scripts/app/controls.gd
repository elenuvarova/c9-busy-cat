class_name Controls
extends Object
## Registers the two buttons from code, so the bindings are readable here
## instead of as serialized events in project.godot. Each button sits under
## its character: the boss on the left, the cat on the right. The mouse and
## touch go by screen half; Main handles those.
##
## Gamepads: with two or more, every button of a pad plays one side, the boss
## and the cat in turn, in the order the pads were plugged in. With only one,
## two people share it: the left hand (D-pad, L1, L2) is the boss, the right
## hand (A B X Y, R1, R2, Start) the cat.

const SIDES: Array[StringName] = [&"boss", &"cat"]
## No Shift: on Windows five presses in a row open the Sticky Keys dialog, which
## takes the keyboard away from the game.
const KEYS := {
	&"boss": [KEY_Z, KEY_A, KEY_LEFT],
	&"cat": [KEY_M, KEY_L, KEY_RIGHT, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE],
}
## The letters the hints name. They also count by what is printed on the key: a Belgian or
## French keyboard has Z, A and M in other places, a German one Z.
const LETTERS: Array[Key] = [KEY_Z, KEY_A, KEY_M, KEY_L]
## One hand's buttons and trigger on a shared pad.
const HAND_BUTTONS := {
	&"boss": [JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_BACK],
	&"cat": [JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_X, JOY_BUTTON_Y, JOY_BUTTON_RIGHT_SHOULDER, JOY_BUTTON_START],
}
const HAND_TRIGGER := {&"boss": JOY_AXIS_TRIGGER_LEFT, &"cat": JOY_AXIS_TRIGGER_RIGHT}
## How far a trigger must be pulled to count.
const TRIGGER_AT := 0.5
## A button held this long is not a player: a pad lies face down, or something
## rests on a key. It is ignored until it is let go, so it cannot block the
## side for everybody else. The longest useful hold, once round the alphabet
## on the name screen, takes 3.6 s.
const STUCK_MSEC := 8000
## The browser's name for the pad in a slot, "" if it may not be asked or the slot is empty.
const PAGE_PAD_NAME := "(function () { try { var p = navigator.getGamepads()[%d]; return p ? p.id : ''; } catch (e) { return ''; } })()"

## One seat for every pad seen so far, the latest to be plugged in last: its number (`pad`,
## -1 when another pad has that number now), what it is (`name`) and its `side`. A pad that
## drops out leaves its seat free and gets it back.
static var _seats: Array[Dictionary] = []
## Pads connected at the last ensure().
static var _pads: Array[int] = []
## When each key, button or trigger that is down went down (msec), by name.
static var _down_since := {}


## Binds the keys and the pads connected now. Safe to call again, as Main does
## whenever a pad comes or goes: rebuilds both actions from scratch. Tests give the
## pads' names.
static func ensure(pads: Array = Input.get_connected_joypads(), now := Time.get_ticks_msec(), names := {}) -> void:
	var pad_held := {}
	for side in SIDES:
		pad_held[side] = _pad_presses(side, pads, now)
	_seat_pads(pads, names)
	_pads.assign(pads)
	for side in SIDES:
		if InputMap.has_action(side):
			# A pad pulled out with its button down never sends the button-up.
			Input.action_release(side)
			InputMap.action_erase_events(side)
		else:
			InputMap.add_action(side, TRIGGER_AT)
		for key: Key in KEYS[side]:
			var e := InputEventKey.new()
			e.physical_keycode = key
			InputMap.action_add_event(side, e)
			if key in LETTERS:
				var printed := InputEventKey.new()
				printed.keycode = key
				InputMap.action_add_event(side, printed)
		for pad in _pads:
			for button: JoyButton in _pad_buttons(side, pad):
				var b := InputEventJoypadButton.new()
				b.button_index = button
				b.device = pad
				InputMap.action_add_event(side, b)
			for axis: JoyAxis in _pad_triggers(side, pad):
				var m := InputEventJoypadMotion.new()
				m.axis = axis
				m.axis_value = 1.0
				m.device = pad
				InputMap.action_add_event(side, m)
		_press_held_keys(side, now)
		for e: InputEvent in pad_held[side]:
			if InputMap.event_is_action(e, side): # a shared pad may have changed hands
				Input.parse_input_event(e)
	Input.flush_buffered_events()


## Gives every pad that was just plugged in a seat: its own if it was here before, else the
## one of the pad it stands in for, else a new one.
static func _seat_pads(pads: Array, names: Dictionary) -> void:
	var free := _seats.filter(func(seat: Dictionary) -> bool: return seat.pad not in pads or seat.pad not in _pads)
	var came := pads.filter(func(pad: int) -> bool: return pad not in _pads)
	# The surest sign first. A cable that comes out may change the number, and two pads of one
	# make may have one name; a single pad is still the one two people share, whatever it is.
	var signs: Array[Callable] = [
		func(seat: Dictionary, pad: int, name: String) -> bool: return seat.pad == pad and seat.name == name,
		func(seat: Dictionary, _pad: int, name: String) -> bool: return seat.name == name,
		func(seat: Dictionary, pad: int, _name: String) -> bool: return seat.pad == pad,
		func(_seat: Dictionary, _pad: int, _name: String) -> bool: return _seats.size() == 1,
	]
	for is_its in signs:
		for pad: int in came.duplicate():
			var name: String = names.get(pad, _pad_name(pad))
			for seat: Dictionary in free:
				if is_its.call(seat, pad, name):
					free.erase(seat)
					came.erase(pad)
					_seats.erase(seat)
					_seats.append({pad = pad, name = name, side = seat.side})
					break
	for seat: Dictionary in free:
		if seat.pad in pads:
			seat.pad = -1
	for pad: int in came:
		_seats.append({pad = pad, name = names.get(pad, _pad_name(pad)), side = SIDES[_seats.size() % SIDES.size()]})
	# Two pads or more, and a side has none: the latest newcomer among them takes it.
	var taken := _seats.filter(func(seat: Dictionary) -> bool: return seat.pad in pads)
	for side in SIDES:
		if taken.size() > 1 and not taken.any(func(seat: Dictionary) -> bool: return seat.side == side):
			taken[-1].side = side


## What a pad is: its make, and its serial number where the system tells it. A browser gives
## every pad it knows the one make "standard", so there the make is in the pad's own name, which
## only the page can read.
static func _pad_name(pad: int) -> String:
	var page_name := ""
	if OS.has_feature("web"):
		page_name = str(JavaScriptBridge.eval(PAGE_PAD_NAME % pad, true))
	return "%s %s %s" % [Input.get_joy_guid(pad), Input.get_joy_info(pad).get("serial_number", ""), page_name]


static func _side_of(pad: int) -> StringName:
	for seat in _seats:
		if seat.pad == pad:
			return seat.side
	return &""


## What one side holds on the pads that stay, as events that press it again.
static func _pad_presses(side: StringName, staying: Array, now: int) -> Array[InputEvent]:
	var out: Array[InputEvent] = []
	for pad in _pads:
		if pad not in staying:
			continue
		for button: JoyButton in _pad_buttons(side, pad):
			if Input.is_joy_button_pressed(pad, button) and not _is_stuck(_button_name(side, pad, button), now):
				var b := InputEventJoypadButton.new()
				b.device = pad
				b.button_index = button
				b.pressed = true
				out.append(b)
		for axis: JoyAxis in _pad_triggers(side, pad):
			if Input.get_joy_axis(pad, axis) >= TRIGGER_AT and not _is_stuck(_axis_name(side, pad, axis), now):
				var m := InputEventJoypadMotion.new()
				m.device = pad
				m.axis = axis
				m.axis_value = Input.get_joy_axis(pad, axis)
				out.append(m)
	return out


static func _key_name(side: StringName, key: Key) -> String:
	return "%s key %d" % [side, key]


static func _button_name(side: StringName, pad: int, button: JoyButton) -> String:
	return "%s pad %d button %d" % [side, pad, button]


static func _axis_name(side: StringName, pad: int, axis: JoyAxis) -> String:
	return "%s pad %d axis %d" % [side, pad, axis]


static func _is_stuck(source: String, now: int) -> bool:
	return _down_since.has(source) and now - int(_down_since[source]) >= STUCK_MSEC


## Rebuilding an action lets go of it, but a finger may still be on a key: that key is pressed
## again the way the keyboard does it, so its own key-up lets go. Not a key something lies on:
## that would be a new press.
static func _press_held_keys(side: StringName, now: int) -> void:
	for key: Key in KEYS[side]:
		if _is_stuck(_key_name(side, key), now):
			continue
		var e := InputEventKey.new()
		e.pressed = true
		if Input.is_physical_key_pressed(key):
			e.physical_keycode = key
		elif key in LETTERS and Input.is_key_pressed(key):
			e.keycode = key
		else:
			continue
		Input.parse_input_event(e)


## Forgets which pad had which side (tests).
static func forget_pads() -> void:
	_seats.clear()
	_pads.clear()
	_down_since.clear()


## True while a single pad is shared by both players.
static func shared_pad() -> bool:
	return _seats.size() == 1


## Whether a pad that is connected now plays this side.
static func has_pad(side: StringName) -> bool:
	return _pads.any(func(pad: int) -> bool: return not _pad_buttons(side, pad).is_empty())


static func _pad_buttons(side: StringName, pad: int) -> Array:
	if shared_pad():
		return HAND_BUTTONS[side]
	return HAND_BUTTONS[&"boss"] + HAND_BUTTONS[&"cat"] if _side_of(pad) == side else []


static func _pad_triggers(side: StringName, pad: int) -> Array:
	if shared_pad():
		return [HAND_TRIGGER[side]]
	return HAND_TRIGGER.values() if _side_of(pad) == side else []


## Whether a person holds this side's button. A tap that went down and up
## between two frames is no longer held, but still counts for this one. Ask
## every frame: that is how a stuck button is told from a new press.
static func held(side: StringName, now := Time.get_ticks_msec()) -> bool:
	var fresh := _is_fresh(side, now)
	return (Input.is_action_pressed(side) and fresh) or Input.is_action_just_pressed(side)


## Whether any of the side's keys or buttons now down was pressed recently
## enough to be a person.
static func _is_fresh(side: StringName, now: int) -> bool:
	var down: Array[String] = []
	for key: Key in KEYS[side]:
		if Input.is_physical_key_pressed(key) or (key in LETTERS and Input.is_key_pressed(key)):
			down.append(_key_name(side, key))
	for pad in _pads:
		for button: JoyButton in _pad_buttons(side, pad):
			if Input.is_joy_button_pressed(pad, button):
				down.append(_button_name(side, pad, button))
		for axis: JoyAxis in _pad_triggers(side, pad):
			if Input.get_joy_axis(pad, axis) >= TRIGGER_AT:
				down.append(_axis_name(side, pad, axis))
	for source: String in _down_since.keys():
		if source.begins_with(side + " ") and source not in down:
			_down_since.erase(source)
	var fresh := down.is_empty() # pressed by code, not by a device
	for source in down:
		if not _down_since.has(source):
			_down_since[source] = now
		fresh = fresh or not _is_stuck(source, now)
	return fresh


## Lets go of the keyboard: when the window loses focus, the key-up goes to
## another window and the button would stay down. Gamepads are heard without
## focus, so what a pad holds stays held.
static func release_keys() -> void:
	for side in SIDES:
		if not _pad_holds(side):
			Input.action_release(side)


static func _pad_holds(side: StringName) -> bool:
	for pad in _pads:
		for button: JoyButton in _pad_buttons(side, pad):
			if Input.is_joy_button_pressed(pad, button):
				return true
		for axis: JoyAxis in _pad_triggers(side, pad):
			if Input.get_joy_axis(pad, axis) >= TRIGGER_AT:
				return true
	return false
