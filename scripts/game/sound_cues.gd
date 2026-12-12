class_name SoundCues
extends RefCounted
## Which sound each event of a day makes. Names sounds only; whoever passes
## `play` (Sound.play, or a test) decides what to do with them. The attract
## demo gets no cues, so the booth does not make noise by itself.

const P = BossMove.Phase

var _run: Run
var _play: Callable
var _quota_rung := false


func _init(run: Run, play: Callable) -> void:
	_run = run
	_play = play
	run.tapped.connect(_on_tapped)
	run.tier_up.connect(_on_tier_up)
	run.banked.connect(_on_banked)
	run.caught.connect(_on_caught)
	run.finished.connect(_on_finished)
	run.boss.phase_changed.connect(_on_boss_phase)


func _on_tapped(counted: bool) -> void:
	# A tap that adds nothing (too fast) stays silent, so mashing does not reward.
	if counted:
		_play.call(&"tap", 1.0 + 0.08 * _run.pot.tier())


func _on_tier_up(tier: int) -> void:
	_play.call(&"tier_up", 1.0 + 0.12 * tier)


func _on_banked(_amount: int, _bonus: int, tell_left: float) -> void:
	_play.call(&"bank", 1.0)
	if tell_left >= 0.0 and tell_left <= _run.tuning.phew_margin:
		_play.call(&"phew", 1.0)
	if not _quota_rung and _run.score >= _run.tuning.quota:
		_quota_rung = true
		_play.call(&"quota", 1.0)


func _on_caught(_lost: int, _strikes: int) -> void:
	_play.call(&"scratch", 1.0)
	_play.call(&"stamp", 1.0)
	_play.call(&"grumble", 1.0)


func _on_finished(_score: int, cause: StringName) -> void:
	match cause:
		&"fired":
			_play.call(&"fired", 1.0)
		&"clocked_out":
			_play.call(&"win", 1.0)
		&"under_quota":
			_play.call(&"day_over", 1.0)


func _on_boss_phase(phase: BossMove.Phase) -> void:
	match phase:
		P.HINT:
			_play.call(&"hm", 1.0)
		P.TURN:
			_play.call(&"turn", 1.0)
		P.LOOK:
			_play.call(&"look", 1.0)
		P.FAKE:
			# Same choice as Poses.boss: odd fakes stretch (a yawn), even ones sneeze.
			_play.call(&"yawn" if _run.boss.fakes % 2 == 1 else &"sneeze", 1.0)
