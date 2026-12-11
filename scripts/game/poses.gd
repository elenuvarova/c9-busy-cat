class_name Poses
extends Object
## Which pose the cat and the boss are in, read straight from a Run. Pure: no
## drawing, no clocks of its own. The boss's turn is picked by how far through
## the TURN phase he is, so the "shoulders turning" frames always line up with
## the rules' tell.

const P = BossMove.Phase

## Cat poses by fun tier while playing (×1, ×2, ×3, ×5).
const CAT_PLAY: Array[StringName] = [&"cat_phone", &"cat_joystick", &"cat_zone", &"cat_party"]


## The cat's pose: the work pose once the streak has ended.
static func cat(run: Run) -> StringName:
	if run.freeze_left > 0.0:
		return &"cat_caught"
	if run.is_playing():
		return CAT_PLAY[clampi(run.pot.tier(), 0, CAT_PLAY.size() - 1)]
	return &"cat_work"


## The boss's pose: {pose, progress}. progress is 0..1 through a turn (the frame
## follows it), or -1 for a looping pose.
static func boss(run: Run) -> Dictionary:
	var b := run.boss
	match b.phase:
		P.TURN:
			return {pose = &"boss_turn", progress = b.tell_progress()}
		P.RETURN:
			return {pose = &"boss_turn", progress = 1.0 - b.tell_progress()}
		P.HINT:
			return {pose = &"boss_ear", progress = b.act_progress()}
		P.FAKE:
			# Alternate the fakes, so the same bluff does not read the same twice.
			var fake := &"boss_stretch" if b.fakes % 2 == 1 else &"boss_sneeze"
			return {pose = fake, progress = b.act_progress()}
		P.LOOK:
			return {pose = &"boss_look", progress = -1.0}
		P.LECTURE:
			return {pose = &"boss_angry", progress = -1.0}
	return {pose = &"boss_back", progress = -1.0}
