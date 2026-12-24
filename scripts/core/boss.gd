class_name Boss
extends RefCounted
## The boss, played with one button. A press shows the ear (HINT). Let go
## before hint_time and it was a FAKE; keep holding and he spends a cup and
## TURNs his shoulders for turn_time, then LOOKs while the button stays down
## (look_min..look_max). Let go during the TURN and he calls it off. Every new
## action needs a fresh press; one made while he turns back, fakes or rests after a
## look counts as soon as he is free, if the button is still down. He sees the cat
## only in LOOK, after look_grace.

signal phase_changed(phase: BossMove.Phase)

const P = BossMove.Phase
const EPS := 0.000001

var phase: BossMove.Phase = P.AWAY
var phase_time := 0.0
var cups_left: int
## Looks begun today, and turns called off before the look.
var looks := 0
var called_off := 0
## Fakes made today (the pose alternates on it).
var fakes := 0

var _tuning: Tuning
var _was_down := false
## Pressed while he could not act yet, and held since.
var _asked := false
var _fake_cool := 0.0
var _look_cool := 0.0
var _lecture_len := 0.0


func _init(tuning: Tuning) -> void:
	_tuning = tuning
	cups_left = tuning.cups


## Advance by dt with the button down or up. A long frame is clamped to
## max_step so a hitch never jumps over the turn.
func step(dt: float, down: bool) -> void:
	var t := clampf(dt, 0.0, _tuning.max_step)
	var press := down and not _was_down
	_was_down = down
	if press:
		_asked = phase == P.RETURN or phase == P.FAKE or (phase == P.AWAY and _look_cool > t)
	elif not down or phase == P.LECTURE:
		_asked = false
	_fake_cool = maxf(_fake_cool - t, 0.0)
	_look_cool = maxf(_look_cool - t, 0.0)
	phase_time += t
	match phase:
		P.AWAY:
			if (press or _asked) and _look_cool <= 0.0:
				_asked = false
				_enter(P.HINT)
		P.HINT:
			if not down:
				if _fake_cool <= 0.0:
					_fake_cool = _tuning.fake_cooldown
					fakes += 1
					_enter(P.FAKE)
				else:
					_enter(P.AWAY)
			elif phase_time + EPS >= _tuning.hint_time:
				if cups_left > 0:
					cups_left -= 1
					_enter(P.TURN)
				else:
					_enter(P.AWAY)
		P.TURN:
			if not down:
				called_off += 1
				_enter(P.RETURN)
			elif phase_time + EPS >= _tuning.turn_time:
				looks += 1
				_enter(P.LOOK)
		P.LOOK:
			if phase_time + EPS >= _tuning.look_max or (not down and phase_time + EPS >= _tuning.look_min):
				_enter(P.RETURN)
		P.RETURN:
			if phase_time + EPS >= _tuning.return_time:
				_look_cool = _tuning.look_cooldown
				_enter(P.AWAY)
		P.FAKE:
			if phase_time + EPS >= _tuning.fake_time:
				_enter(P.AWAY)
		P.LECTURE:
			if phase_time + EPS >= _lecture_len:
				_enter(P.AWAY)


## Treat the button as already down: the press that joined is no move. An ear that is up then
## was raised by somebody else (the bot): it drops, or this press would make a bluff or a turn of it.
func swallow_press() -> void:
	if phase == P.HINT:
		_was_down = false # not held out: no word about an empty cup
		_enter(P.AWAY)
	_was_down = true
	_asked = false


## True when the boss is looking and the grace has passed.
func sees() -> bool:
	return phase == P.LOOK and phase_time > _tuning.look_grace + EPS


## Seconds until the boss sees the cat, during the TURN or the look's grace;
## -1 otherwise. A HINT is not counted: it may be a fake.
func tell_left() -> float:
	if phase == P.TURN:
		return _tuning.turn_time - phase_time + _tuning.look_grace
	if phase == P.LOOK and not sees():
		return _tuning.look_grace - phase_time
	return -1.0


## How far through the TURN (or the RETURN) he is, 0..1; 1 in LOOK, else 0.
func tell_progress() -> float:
	match phase:
		P.TURN:
			return clampf(phase_time / _tuning.turn_time, 0.0, 1.0)
		P.RETURN:
			return clampf(phase_time / _tuning.return_time, 0.0, 1.0)
		P.LOOK:
			return 1.0
	return 0.0


## How far through a HINT or a FAKE he is, 0..1; else 0.
func act_progress() -> float:
	if phase != P.HINT and phase != P.FAKE:
		return 0.0
	var total := phase_time + phase_left()
	return clampf(phase_time / total, 0.0, 1.0) if total > 0.0 else 0.0


## Seconds left in the current timed phase, or -1 when it waits on the button.
func phase_left() -> float:
	match phase:
		P.HINT:
			return _tuning.hint_time - phase_time
		P.TURN:
			return _tuning.turn_time - phase_time
		P.RETURN:
			return _tuning.return_time - phase_time
		P.FAKE:
			return _tuning.fake_time - phase_time
		P.LECTURE:
			return _lecture_len - phase_time
	return -1.0


## The boss lectures the cat for this long; the button does nothing meanwhile.
func lecture(seconds: float) -> void:
	_lecture_len = seconds
	_enter(P.LECTURE)


## The button as the last step found it: a hint that ended with it down was held out,
## one that ended with it up was let go.
func button_down() -> bool:
	return _was_down


## True while what he does depends on the button staying down.
func follows_button() -> bool:
	return phase == P.HINT or phase == P.TURN or phase == P.LOOK


## True while a press made too soon is held and will count when he is free.
func waiting() -> bool:
	return _asked


## True when a fresh press now would start an action.
func ready() -> bool:
	return phase == P.AWAY and _look_cool <= 0.0


func _enter(p: BossMove.Phase) -> void:
	phase = p
	phase_time = 0.0
	phase_changed.emit(p)
