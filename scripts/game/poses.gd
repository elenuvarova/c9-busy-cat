class_name Poses
extends Object
## Which pose the cat and the boss are in, read straight from a Run. Pure: no
## drawing, no clocks of its own. The boss's turn is picked by how far through
## the TURN phase he is, so the "shoulders turning" frames always line up with
## the rules' tell, whatever the turn's length that hour.

const P = BossMove.Phase
const K = BossMove.Kind

## Cat poses by fun tier while playing (×1, ×2, ×3, ×5).
const CAT_PLAY: Array[StringName] = [&"cat_phone", &"cat_joystick", &"cat_zone", &"cat_party"]


## The cat's pose. A release shows the work pose in the same step.
static func cat(run: Run) -> StringName:
	if run.freeze_left > 0.0:
		return &"cat_caught"
	if run.is_playing():
		return CAT_PLAY[clampi(run.pot.tier(), 0, CAT_PLAY.size() - 1)]
	return &"cat_work"


## The boss's pose: {pose, progress}. progress is 0..1 through a turn (the frame
## follows it), or -1 for a looping pose. pose is &"" while he is out of the room.
static func boss(run: Run) -> Dictionary:
	var b := run.boss
	if is_out(run):
		return {pose = &"", progress = -1.0}
	match b.phase:
		P.TURN:
			return {pose = &"boss_turn", progress = _through(b)}
		P.RETURN:
			if b.move == K.STEP_OUT:
				return {pose = &"boss_look", progress = -1.0}
			return {pose = &"boss_turn", progress = 1.0 - _through(b)}
		P.LOOK:
			return {pose = &"boss_look", progress = -1.0}
		P.LECTURE:
			return {pose = &"boss_angry", progress = -1.0}
	return {pose = &"boss_back", progress = -1.0}


## True while the boss has left the room (phone call, door handle about to turn).
static func is_out(run: Run) -> bool:
	var b := run.boss
	if b.phase == P.OUT or b.phase == P.HANDLE:
		return true
	return b.move == K.STEP_OUT and b.phase == P.HINT and b.phase_time > 0.3


## True when the boss looks from the doorway instead of from his spot.
static func in_door(run: Run) -> bool:
	var b := run.boss
	return b.move == K.STEP_OUT and (b.phase == P.LOOK or b.phase == P.RETURN)


static func _through(b: BossBrain) -> float:
	return clampf(b.phase_time / maxf(b.phase_time + b.phase_left, 0.0001), 0.0, 1.0)
