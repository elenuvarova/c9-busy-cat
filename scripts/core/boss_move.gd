class_name BossMove
extends RefCounted
## The boss's moves as lists of [phase, seconds] beats. Only TURN and HANDLE are
## "for sure" tells; HINT means "maybe". The boss sees the cat only in LOOK.

enum Kind { GLANCE, FAKE, STEP_OUT, DOUBLE_TAKE, STARE }
enum Phase { AWAY, HINT, TURN, LOOK, RETURN, OUT, HANDLE, LECTURE, SNEEZE }


## The beats of one move at this hour. turn_scale stretches TURN and HANDLE only
## (mercy after a warning, the slow first turn).
static func beats(kind: Kind, tuning: Tuning, hour: int, rng: RandomNumberGenerator, turn_scale: float = 1.0) -> Array:
	var turn := turn_time(tuning, hour) * turn_scale
	match kind:
		Kind.FAKE:
			return [[Phase.HINT, tuning.hint_time], [Phase.SNEEZE, tuning.sneeze_time]]
		Kind.STEP_OUT:
			return [
				[Phase.HINT, tuning.hint_time],
				[Phase.OUT, rng.randf_range(tuning.out_min, tuning.out_max)],
				[Phase.HANDLE, tuning.handle_time * turn_scale],
				[Phase.LOOK, tuning.look_time],
				[Phase.RETURN, tuning.step_return_time],
			]
		Kind.DOUBLE_TAKE:
			return [
				[Phase.HINT, tuning.hint_time],
				[Phase.TURN, turn],
				[Phase.LOOK, tuning.look_time],
				[Phase.RETURN, tuning.return_time],
				[Phase.AWAY, tuning.double_gap],
				[Phase.TURN, tuning.double_turn * turn_scale],
				[Phase.LOOK, tuning.look_time],
				[Phase.RETURN, tuning.return_time],
			]
		Kind.STARE:
			return [[Phase.HINT, tuning.hint_time], [Phase.TURN, turn], [Phase.LOOK, tuning.stare_time], [Phase.RETURN, tuning.return_time]]
	return [[Phase.HINT, tuning.hint_time], [Phase.TURN, turn], [Phase.LOOK, tuning.look_time], [Phase.RETURN, tuning.return_time]]


## Shoulder-turn length at this hour.
static func turn_time(tuning: Tuning, hour: int) -> float:
	var t := tuning.turn_times[0]
	for i in tuning.turn_from_hours.size():
		if hour >= tuning.turn_from_hours[i]:
			t = tuning.turn_times[i]
	return t
