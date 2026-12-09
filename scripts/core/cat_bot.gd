class_name CatBot
extends RefCounted
## A player stand-in that reacts only to what a person would see (the boss's
## phase and how long it has lasted), with a human delay. Used by the attract
## screen, the soak test and the balance simulation.
##   novice: lets go at the "?" too, and is slow to press again
##   calm:   lets go when the shoulders turn or the handle moves
##   expert: holds until the last moment of the turn and presses again at once

const P = BossMove.Phase
const SKILLS: Array[StringName] = [&"novice", &"calm", &"expert"]

## Seconds to react to a tell, seconds to dare pressing again, and how much a
## reaction varies (0.5 = ±50 %).
const REACTION := {&"novice": 0.35, &"calm": 0.3, &"expert": 0.0}
const HESITATION := {&"novice": 1.0, &"calm": 0.4, &"expert": 0.0}
const JITTER := 0.3
## The expert lets go this many seconds before the boss would see the cat.
const EXPERT_MARGIN := 0.15

var skill: StringName
var _rng := RandomNumberGenerator.new()
var _held := false
var _reaction := 0.0
var _hesitation := 0.0
var _phase := -1


func _init(seed: int, bot_skill: StringName = &"calm") -> void:
	skill = bot_skill
	_rng.seed = seed
	_roll()


func decide(run: Run) -> bool:
	var boss := run.boss
	if boss.phase != _phase:
		_phase = boss.phase
		_roll()
	if skill == &"expert":
		_held = _expert(boss)
		return _held
	var alarm := boss.phase in [P.TURN, P.HANDLE, P.LOOK] or (skill == &"novice" and boss.phase == P.HINT)
	if _held and alarm and boss.phase_time >= _reaction:
		_held = false
	elif not _held and _calm_phase(boss.phase) and boss.phase_time >= _hesitation:
		_held = true
	return _held


func _expert(boss: BossBrain) -> bool:
	if boss.phase == P.LOOK or boss.phase == P.LECTURE:
		return false
	var left := boss.tell_left()
	return left < 0.0 or left > EXPERT_MARGIN


func _calm_phase(phase: int) -> bool:
	if skill == &"novice":
		return phase == P.AWAY or phase == P.OUT
	return phase in [P.AWAY, P.OUT, P.HINT, P.SNEEZE]


func _roll() -> void:
	var k := 1.0 + _rng.randf_range(-JITTER, JITTER)
	_reaction = REACTION[skill] * k
	_hesitation = HESITATION[skill] * k


## Plays `runs` days with this skill and returns median score, median length
## and the share of days that ended fired.
static func simulate(tuning: Tuning, bot_skill: StringName, runs: int, dt: float) -> Dictionary:
	var scores: Array[float] = []
	var lengths: Array[float] = []
	var fired := 0
	for seed in runs:
		var run := Run.new(tuning, seed)
		var bot := CatBot.new(seed + 1000, bot_skill)
		while not run.is_over:
			run.step(dt, bot.decide(run))
		scores.append(run.score)
		lengths.append(run.elapsed)
		if run.strikes >= tuning.strikes_to_fire:
			fired += 1
	return {median_score = _median(scores), median_length = _median(lengths), fired_share = float(fired) / maxf(runs, 1)}


static func _median(values: Array[float]) -> float:
	values.sort()
	if values.is_empty():
		return 0.0
	var mid := values.size() / 2
	return values[mid] if values.size() % 2 == 1 else (values[mid - 1] + values[mid]) / 2.0
