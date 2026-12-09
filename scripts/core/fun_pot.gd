class_name FunPot
extends RefCounted
## FUN piles up here while the button is held. The longer the unbroken hold,
## the higher the multiplier. Letting go banks it; getting caught loses it.

var pot := 0.0
var hold_time := 0.0

var _tuning: Tuning


func _init(tuning: Tuning) -> void:
	_tuning = tuning


## Adds dt seconds of holding. Returns the new tier if the multiplier grew, else -1.
func tick(dt: float) -> int:
	var before := tier()
	var left := maxf(dt, 0.0)
	# Split the step at tier boundaries so one long step pays the same as many short ones.
	while left > 0.0:
		var t := tier()
		var chunk := left
		if t + 1 < _tuning.tier_starts.size():
			chunk = minf(left, _tuning.tier_starts[t + 1] - hold_time)
		if chunk <= 0.0:
			break
		pot += _tuning.fun_rate * _tuning.tier_mults[t] * chunk
		hold_time += chunk
		left -= chunk
	var after := tier()
	return after if after > before else -1


func tier() -> int:
	var t := 0
	for i in _tuning.tier_starts.size():
		if hold_time + 0.0001 >= _tuning.tier_starts[i]:
			t = i
	return t


func mult() -> int:
	return _tuning.tier_mults[tier()]


## Moves the pot into the score. lateness 0..1 is how late in the boss's turn
## the player let go; it adds up to close_call_bonus of the pot.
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
	hold_time = 0.0
