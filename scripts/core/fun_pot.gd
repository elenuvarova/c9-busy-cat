class_name FunPot
extends RefCounted
## FUN piles up here while the cat taps. Every tap adds FUN; the longer the
## unbroken streak of taps, the higher the multiplier. A pause ends the streak
## (the owner then banks it); getting caught loses it.

var pot := 0.0
## Seconds since the streak's first tap.
var streak_time := 0.0
## Seconds since the last tap.
var since_tap := 0.0

var _tuning: Tuning
var _started := false
var _since_counted := 0.0


func _init(tuning: Tuning) -> void:
	_tuning = tuning


## One tap. Starts a streak if none is running. Returns true if it added FUN
## (taps faster than min_tap_gap add nothing).
func tap() -> bool:
	if not live():
		_reset()
		_started = true
		_since_counted = INF
	since_tap = 0.0
	if _since_counted + 0.0001 < _tuning.min_tap_gap:
		return false
	_since_counted = 0.0
	pot += _tuning.tap_fun * mult()
	return true


## Advances the streak clock. Returns the new tier if the multiplier grew, else -1.
func tick(dt: float) -> int:
	if not _started:
		return -1
	var before := tier()
	var d := maxf(dt, 0.0)
	since_tap += d
	_since_counted += d
	if since_tap < _tuning.streak_gap:
		streak_time += d
	var after := tier()
	return after if after > before else -1


## True while a streak is running: a tap came less than streak_gap ago.
func live() -> bool:
	return _started and since_tap + 0.0001 < _tuning.streak_gap


## True once a streak has paused long enough to end; the owner banks it.
func ended() -> bool:
	return _started and not live()


func tier() -> int:
	var t := 0
	for i in _tuning.tier_starts.size():
		if streak_time + 0.0001 >= _tuning.tier_starts[i]:
			t = i
	return t


func mult() -> int:
	return _tuning.tier_mults[tier()]


## Moves the pot into the score. lateness 0..1 is how late in the boss's turn
## the cat stopped; it adds up to close_call_bonus of the pot.
func bank(lateness: float = 0.0) -> int:
	var total := roundi(pot * (1.0 + _tuning.close_call_bonus * clampf(lateness, 0.0, 1.0)))
	_reset()
	return total


## Loses the pot. Returns how much was lost.
func bust() -> int:
	var lost := roundi(pot)
	_reset()
	return lost


func _reset() -> void:
	pot = 0.0
	streak_time = 0.0
	since_tap = 0.0
	_since_counted = 0.0
	_started = false
