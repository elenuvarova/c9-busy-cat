class_name BossBrain
extends RefCounted
## Decides which move the boss makes and when, and tracks the current phase.
## Seeded, so one seed gives one day. The boss sees the cat only in LOOK, after
## look_grace seconds; every LOOK follows a TURN or HANDLE tell.

signal phase_changed(phase: BossMove.Phase)

const P = BossMove.Phase
const K = BossMove.Kind

var phase: BossMove.Phase = P.AWAY
var phase_time := 0.0
var phase_left := 0.0
## The move in progress, or -1 while pausing between moves.
var move: int = -1

var _tuning: Tuning
var _rng := RandomNumberGenerator.new()
var _beats: Array = []
var _first := true
var _lunch_done := false
var _mercy := 0
var _last_kind: int = -1


func _init(tuning: Tuning, seed: int) -> void:
	_tuning = tuning
	_rng.seed = seed
	phase_left = tuning.first_hint_at


func step(dt: float, hour: int) -> void:
	var left := maxf(dt, 0.0)
	while left > 0.0:
		var used := minf(left, phase_left)
		phase_time += used
		phase_left -= used
		left -= used
		if phase_left <= 0.0:
			_next(hour)


## True when the boss is looking and the grace has passed.
func sees() -> bool:
	return phase == P.LOOK and phase_time + 0.00001 >= _tuning.look_grace


## Seconds until the boss sees the cat, during a TURN or HANDLE tell or the
## look's grace; -1 otherwise.
func tell_left() -> float:
	if phase == P.TURN or phase == P.HANDLE:
		return phase_left + _tuning.look_grace
	if phase == P.LOOK and not sees():
		return _tuning.look_grace - phase_time
	return -1.0


## How far through the current tell the boss is, 0..1 (1 inside the look's grace); 0 otherwise.
func tell_progress() -> float:
	if phase == P.TURN or phase == P.HANDLE:
		return phase_time / maxf(phase_time + phase_left, 0.0001)
	if phase == P.LOOK and not sees():
		return 1.0
	return 0.0


## The boss lectures the cat for this long, then pauses; the next turns are slower.
func lecture(seconds: float) -> void:
	_beats.clear()
	move = -1
	_mercy = _tuning.mercy_turns
	_enter(P.LECTURE, seconds)


## Pause between moves at this hour: x = shortest, y = longest.
static func pause_bounds(tuning: Tuning, hour: int) -> Vector2:
	var k := clampf((hour - 9) / 8.0, 0.0, 1.0)
	return tuning.pause_morning.lerp(tuning.pause_evening, k)


func _next(hour: int) -> void:
	if not _beats.is_empty():
		var beat: Array = _beats.pop_front()
		_enter(beat[0], beat[1])
		return
	if phase == P.AWAY and move == -1:
		_start_move(hour)
		return
	# A move or a lecture just ended: pause.
	move = -1
	var b := pause_bounds(_tuning, hour)
	_enter(P.AWAY, _rng.randf_range(b.x, b.y))


func _start_move(hour: int) -> void:
	var kind := _pick(hour)
	_last_kind = kind
	var scale := 1.0
	if _first:
		scale = _tuning.first_turn / BossMove.turn_time(_tuning, hour)
		_first = false
	elif _mercy > 0 and kind != K.FAKE:
		scale = _tuning.mercy_scale
		_mercy -= 1
	move = kind
	_beats = BossMove.beats(kind, _tuning, hour, _rng, scale)
	_next(hour)


func _pick(hour: int) -> BossMove.Kind:
	if _first:
		return K.GLANCE
	if hour == _tuning.lunch_hour and not _lunch_done:
		_lunch_done = true
		return K.STEP_OUT
	# A fake or a step out never comes twice in a row: the second one would only stall the day.
	var kinds: Array[int] = [K.GLANCE]
	if hour >= _tuning.fake_from and _last_kind != K.FAKE:
		kinds.append(K.FAKE)
	if hour >= _tuning.step_out_from and _last_kind != K.STEP_OUT:
		kinds.append(K.STEP_OUT)
	if hour >= _tuning.double_take_from:
		kinds.append(K.DOUBLE_TAKE)
	if hour >= _tuning.stare_from:
		kinds.append(K.STARE)
	var total := 0
	for k in kinds:
		total += _tuning.move_weights[k]
	var roll := _rng.randi_range(1, total)
	for k in kinds:
		roll -= _tuning.move_weights[k]
		if roll <= 0:
			return k
	return K.GLANCE


func _enter(next: BossMove.Phase, seconds: float) -> void:
	phase = next
	phase_time = 0.0
	phase_left = maxf(seconds, 0.0001)
	phase_changed.emit(phase)
