class_name DayStats
extends RefCounted
## What happened during one workday, for the timesheet.

const DAY_MINUTES := 9 * 60
const VERDICTS: Array[String] = [
	"Model employee. HR is concerned.",
	"Quiet quitter",
	"Senior Slacker",
	"Vice President of Naps",
	"PROMOTED to Chief Fun Officer",
]

## Seconds the cat's streak was running (the cat playing).
var play_time := 0.0
## Cat presses, counted or not.
var taps := 0
## Banks whose last tap came during the boss's turn or the look's grace.
var close_calls := 0
## Smallest time left before the boss would have seen the cat, at a release; -1 if none.
var best_tell_left := -1.0
## Largest single bank.
var best_bank := 0
var catches := 0
## Highest multiplier tier reached.
var top_tier := 0


## Workday minutes spent playing, out of 9 hours, for a run of this length.
func played_minutes(run_length: float) -> int:
	return roundi(clampf(play_time / maxf(run_length, 0.001), 0.0, 1.0) * DAY_MINUTES)


func worked_minutes(run_length: float) -> int:
	return DAY_MINUTES - played_minutes(run_length)


static func verdict(score: int, cause: StringName, fired_hour: int, tuning: Tuning) -> String:
	if cause == &"fired":
		if fired_hour < tuning.lunch_hour:
			return "FIRED BEFORE LUNCH. A record."
		return 'FIRED. Reason: "cat."'
	if cause == &"under_quota":
		return VERDICTS[0]
	var rank := 0
	for threshold in tuning.verdict_scores:
		if score >= threshold:
			rank += 1
	return VERDICTS[rank]


static func spotless_bonus(score: int, catches: int, tuning: Tuning) -> int:
	return roundi(score * tuning.spotless_share) if catches == 0 else 0
