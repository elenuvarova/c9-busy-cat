class_name MonkeyBot
extends RefCounted
## One hand of the worst visitor a booth can get: seeded random presses with no
## sense in them. Mashes, holds for ever, walks away, presses for a single
## frame, and sometimes plays its side well. The monkey has two hands, one per
## button, each with its own mood.

enum Mood { MASH, HOLD, AWAY, FLAIL, RHYTHM, ONE_FRAME, PLAY_WELL }

var mood := Mood.FLAIL
var _cat_side: bool
var _rng := RandomNumberGenerator.new()
var _left := 0.0
var _down := false
var _flip_in := 0.0
var _cat: CatBot
var _boss: BossBot


func _init(seed_value: int, cat_side: bool) -> void:
	_rng.seed = seed_value * 2 + int(cat_side)
	_cat_side = cat_side


func decide(run: Run, dt: float) -> bool:
	_left -= dt
	if _left <= 0.0:
		_new_mood()
	match mood:
		Mood.HOLD:
			return true
		Mood.AWAY:
			return false
		Mood.MASH:
			_flip(dt, 0.01, 0.08)
		Mood.FLAIL:
			_flip(dt, 0.02, 1.2)
		Mood.RHYTHM:
			_flip(dt, 0.08, 0.14)
		Mood.ONE_FRAME:
			_down = not _down and _rng.randf() < 0.05
		Mood.PLAY_WELL:
			if run == null or run.is_over:
				return chance(0.05)
			return _cat.decide(run, dt) if _cat_side else _boss.decide(run, dt)
	return _down


func chance(p: float) -> bool:
	return _rng.randf() < p


func pick(n: int) -> int:
	return _rng.randi_range(0, n - 1)


func _new_mood() -> void:
	mood = pick(Mood.size()) as Mood
	_down = false
	_flip_in = 0.0
	_left = _rng.randf_range(0.2, 8.0)
	match mood:
		Mood.HOLD, Mood.AWAY:
			_left = _rng.randf_range(1.0, 40.0)
		Mood.PLAY_WELL:
			_left = _rng.randf_range(10.0, 90.0)
			var skill := pick(3)
			_cat = CatBot.new(_rng.randi(), CatBot.SKILLS[skill])
			_boss = BossBot.new(_rng.randi(), BossBot.SKILLS[skill])


func _flip(dt: float, shortest: float, longest: float) -> void:
	_flip_in -= dt
	if _flip_in <= 0.0:
		_down = not _down
		_flip_in = _rng.randf_range(shortest, longest)
