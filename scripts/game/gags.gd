class_name Gags
extends Object
## Words and poses that make the office funny. Picked with their own random
## numbers, so they never change the rules.

const TIER_LABELS: Array[String] = ["", "GAMING", "IN THE ZONE", "PARTY!"]
const TIER_PROPS: Array[String] = ["phone under the desk", "joystick", "headphones, chips", "disco ball"]
const WORK_POSES: Array[String] = [
	"types furiously",
	"on the phone, nodding",
	"studies fish sales",
	"shuffles papers",
	"asleep, painted-on eyes",
	"sips WORLD'S OKAYEST EMPLOYEE",
]
## Work captions that have their own art; the rest use the typing pose.
const WORK_SPRITES := {
	"shuffles papers": &"cat_papers",
	"sips WORLD'S OKAYEST EMPLOYEE": &"cat_mug",
	"studies fish sales": &"cat_fish",
	"asleep, painted-on eyes": &"cat_sleep",
	"on the phone, nodding": &"cat_call",
}
const NOTHING_SEEN: Array[String] = ["Hm.", "Good.", "Synergy.", "Circle back.", "Per my last email.", "Let's take this offline."]
const CAUGHT_LINES: Array[String] = ["Is that a phone?", "Is that a joystick?", "Are those MY snacks?", "Is that... a disco ball?"]
const WARNINGS: Array[String] = ["VERBAL WARNING", "WRITTEN WARNING", "FIRED"]
const BOARD: Array[String] = ["Q4 UP", "SYNERGY", "KPIs", "LUNCH?", "FISH?", "ALIGN", "Q4 UP!!", "SYNERGY 2", "HOME?", "HOME"]


static func tier_label(tier: int, mult: int) -> String:
	return "" if tier == 0 else "x%d %s" % [mult, TIER_LABELS[tier]]


static func work_sprite(caption: String) -> StringName:
	return WORK_SPRITES.get(caption, &"cat_work")


static func caught_line(tier: int) -> String:
	return CAUGHT_LINES[clampi(tier, 0, CAUGHT_LINES.size() - 1)]


static func warning(strikes: int) -> String:
	return WARNINGS[clampi(strikes - 1, 0, WARNINGS.size() - 1)]


static func board(hour: int) -> String:
	return BOARD[clampi(hour - 9, 0, BOARD.size() - 1)]
