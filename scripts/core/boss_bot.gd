class_name BossBot
extends RefCounted
## A boss player stand-in. Between actions it waits; then it either fakes
## (a short press) or turns (a long press, holding the look a while). It sees
## what a person at the left button sees: whether the cat is dancing and how
## wild the dance is (the multiplier tier).
##   weak:    slow and random, fakes little, spends cups early
##   average: fakes now and then, turns more when the cat is on a roll
##   strong:  fakes often to break streaks, saves cups for big multipliers

const SKILLS: Array[StringName] = [&"weak", &"average", &"strong"]

## Seconds between actions (min, max); chance an action is a fake; the
## multiplier tier that makes it turn at once; how long it holds the look.
const WAIT := {&"weak": Vector2(2.5, 6.0), &"average": Vector2(1.5, 4.0), &"strong": Vector2(0.8, 2.5)}
const FAKE_SHARE := {&"weak": 0.2, &"average": 0.4, &"strong": 0.55}
const ROLL_TIER := {&"weak": 9, &"average": 2, &"strong": 1}
const LOOK_HOLD := {&"weak": Vector2(0.5, 0.8), &"average": Vector2(0.6, 1.2), &"strong": Vector2(0.8, 1.6)}
## Seconds a person needs to notice the cat's dance and press.
const NOTICE := 0.3

var skill: StringName
var _rng := RandomNumberGenerator.new()
var _wait := 0.0
var _hold := 0.0
var _rolling := 0.0


func _init(seed: int, bot_skill: StringName = &"average") -> void:
	skill = bot_skill
	_rng.seed = seed
	_wait = _rng.randf_range(WAIT[skill].x, WAIT[skill].y)


## Whether the boss button is down this frame.
func decide(run: Run, dt: float) -> bool:
	if _hold > 0.0:
		_hold -= dt
		return _hold > 0.0
	var boss := run.boss
	if not boss.ready():
		return false
	_wait -= dt
	_rolling = _rolling + dt if run.is_playing() and run.pot.tier() >= ROLL_TIER[skill] else 0.0
	var on_a_roll := _rolling >= NOTICE
	if _wait > 0.0 and not (on_a_roll and boss.cups_left > 0):
		return false
	_wait = _rng.randf_range(WAIT[skill].x, WAIT[skill].y)
	if on_a_roll and boss.cups_left > 0:
		return _turn(run)
	if _rng.randf() < FAKE_SHARE[skill] or not _can_spend_cup(run):
		_hold = _rng.randf_range(0.05, 0.15)
		return true
	return _turn(run)


func _turn(run: Run) -> bool:
	var t := run.tuning
	_hold = t.hint_time + t.turn_time + _rng.randf_range(LOOK_HOLD[skill].x, LOOK_HOLD[skill].y)
	_rolling = 0.0
	return true


## Strong bosses keep cups for later in the day; weak ones spend freely.
func _can_spend_cup(run: Run) -> bool:
	var cups := run.boss.cups_left
	if cups <= 0:
		return false
	if skill == &"weak":
		return true
	var day_left := 1.0 - run.elapsed / run.tuning.day_length
	return cups > floori(day_left * run.tuning.cups) - 1
