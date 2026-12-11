class_name DemoScript
extends RefCounted
## Both buttons for the attract demo, scripted so every demo shows the whole
## game in attract_demo_time: the cat taps up a multiplier, the boss holds his
## button from BOSS_FROM to BOSS_UNTIL, the cat keeps tapping through the look
## and is caught once, then parties again after the lecture.

const TAP_PERIOD := 0.16
const BOSS_FROM := 2.0
const BOSS_UNTIL := 4.0

var _t := 0.0


## Returns (cat down, boss down) as x and y: 1.0 for down.
func decide(_run: Run, dt: float) -> Vector2:
	_t += dt
	var cat := fmod(_t, TAP_PERIOD) < TAP_PERIOD / 2.0
	var boss := _t >= BOSS_FROM and _t < BOSS_UNTIL
	return Vector2(float(cat), float(boss))


## The demo strip: what the queue is watching, in a few words.
static func caption(phase: BossMove.Phase, mult: int) -> String:
	match phase:
		BossMove.Phase.HINT, BossMove.Phase.FAKE:
			return "his ear twitches..."
		BossMove.Phase.TURN:
			return "he turns round: STOP tapping!"
		BossMove.Phase.LOOK:
			return "too late: CAUGHT"
		BossMove.Phase.LECTURE:
			return "3 warnings = fired"
	return "cat: tap tap tap  FUN x%d" % mult
