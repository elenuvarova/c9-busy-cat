class_name CatBot
extends RefCounted
## A cat player stand-in. It taps at a human rhythm and reacts only to what a
## person would see: the boss's phase and how long it has lasted.
##   novice: stops at the ear ("?") too, and is slow to start again
##   calm:   stops once the shoulders turn
##   expert: taps until late in the turn and starts again at once
## Now and then any of them misses a turn and taps on: the share of misses is
## a guess until the playtest.

const P = BossMove.Phase
const SKILLS: Array[StringName] = [&"novice", &"calm", &"expert"]

## Taps per second; seconds to react to the turn; seconds to dare start again;
## chance to miss a turn entirely.
const RATE := {&"novice": 4.0, &"calm": 5.0, &"expert": 6.0}
const REACTION := {&"novice": 0.3, &"calm": 0.3, &"expert": 0.0}
const HESITATION := {&"novice": 0.9, &"calm": 0.4, &"expert": 0.1}
const MISS := {&"novice": 0.25, &"calm": 0.12, &"expert": 0.06}
const JITTER := 0.3
## The expert stops this many seconds before the boss would see.
const EXPERT_MARGIN := 0.2

var skill: StringName
var _rng := RandomNumberGenerator.new()
var _phase := -1
var _since_phase := 0.0
var _reaction := 0.0
var _hesitation := 0.0
var _missing := false
var _until_tap := 0.0
## Whether the bot wanted to tap last frame, and when the phase changed.
var _active := false
var _was_active := false


func _init(seed: int, bot_skill: StringName = &"calm") -> void:
	skill = bot_skill
	_rng.seed = seed
	_roll()


## Whether the cat button is down this frame. A tap is one frame down.
func decide(run: Run, dt: float) -> bool:
	var boss := run.boss
	if boss.phase != _phase:
		_phase = boss.phase
		_since_phase = 0.0
		_was_active = _active
		_roll()
	else:
		_since_phase += dt
	_until_tap -= dt
	_active = _wants_to_tap(boss)
	if not _active:
		return false
	if _until_tap > 0.0:
		return false
	_until_tap = (1.0 / RATE[skill]) * (1.0 + _rng.randf_range(-JITTER, JITTER) * 0.5)
	return true


func _wants_to_tap(boss: Boss) -> bool:
	match boss.phase:
		P.LECTURE:
			return false
		P.AWAY:
			return _was_active or _since_phase >= _hesitation
		P.FAKE:
			return skill != &"novice" and _since_phase >= _hesitation
		P.HINT:
			return skill != &"novice" or _missing or _since_phase < _reaction
		P.TURN:
			if _missing:
				return true
			if skill == &"expert":
				return boss.tell_left() > EXPERT_MARGIN
			return _since_phase < _reaction
		P.LOOK:
			return _missing
		P.RETURN:
			return skill == &"expert" and _since_phase >= _hesitation
	return false


func _roll() -> void:
	var k := 1.0 + _rng.randf_range(-JITTER, JITTER)
	_reaction = REACTION[skill] * k
	_hesitation = HESITATION[skill] * k
	if _phase == P.HINT:
		_missing = _rng.randf() < MISS[skill]
	elif _phase != P.TURN and _phase != P.LOOK:
		_missing = false
