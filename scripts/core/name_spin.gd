class_name NameSpin
extends RefCounted
## Three letters with one button. Hold it and the letter spins A→Z→A, one step
## every name_step seconds; let go and, after name_lock seconds untouched, the
## letter is set and the next one starts at A. A slot nobody touched never
## sets. A button already down when the screen opens spins nothing until it
## has been let go once.

const LETTERS := "ABCDEFGHIJKLMNOPQRSTUVWXYZ"
const SLOTS := 3
const _EPS := 0.0001

## The slot being spun, 0..2; 3 once the name is done.
var slot := 0

var _tuning: Tuning
var _letters: PackedInt32Array = PackedInt32Array([0, 0, 0])
## The button has been seen up since the screen opened.
var _ready := false
var _touched := false
var _spin := 0.0
var _quiet := 0.0


func _init(tuning: Tuning) -> void:
	_tuning = tuning


## One frame; returns true once the third letter is set.
func tick(dt: float, held: bool) -> bool:
	if slot >= SLOTS:
		return true
	if not _ready:
		_ready = not held
		return false
	if held:
		_touched = true
		_quiet = 0.0
		_spin += dt
		# One letter a frame at most: nobody can stop at a letter a long frame jumped over.
		if _spin + _EPS >= _tuning.name_step:
			_spin = fmod(_spin - _tuning.name_step, _tuning.name_step)
			_letters[slot] = (_letters[slot] + 1) % LETTERS.length()
		return false
	_spin = 0.0
	if not _touched:
		return false
	_quiet += dt
	if _quiet + _EPS >= _tuning.name_lock:
		slot += 1
		_touched = false
		_quiet = 0.0
	return slot >= SLOTS


## The button counts as held from before: a press used up elsewhere (the operator menu)
## touches no letter.
func swallow_press() -> void:
	_ready = false


func name() -> String:
	var out := ""
	for i in SLOTS:
		out += LETTERS[_letters[i]]
	return out


## 0..1 of the countdown that sets the current letter; 0 while held or untouched.
func lock_progress() -> float:
	if not _touched or slot >= SLOTS:
		return 0.0
	return clampf(_quiet / _tuning.name_lock, 0.0, 1.0)
