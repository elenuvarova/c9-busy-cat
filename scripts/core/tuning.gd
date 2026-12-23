class_name Tuning
extends Resource
## Every balance number in the duel. The live values are in res://data/tuning.tres;
## the defaults here are the design's starting values (docs/design.md).

const CUP_SECONDS := 15.0

@export_group("Cat")
## FUN per counted tap at ×1.
@export var tap_fun: float = 4.0
## Taps closer together than this add no FUN (mashing faster than a rhythm does not pay).
@export var min_tap_gap: float = 0.12
## A pause this long ends the streak: the pot banks and the multiplier resets (s).
@export var streak_gap: float = 0.5
## Seconds into an unbroken streak at which each multiplier starts.
@export var tier_starts: PackedFloat32Array = PackedFloat32Array([0.0, 1.5, 3.5, 6.0])
## Multiplier for each tier.
@export var tier_mults: PackedInt32Array = PackedInt32Array([1, 2, 3, 5])
## Bonus share of the pot for stopping at the very last moment of the boss's turn.
@export var close_call_bonus: float = 0.5
## FUN the cat needs by 18:00, or the boss wins anyway.
@export var quota: int = 1650

@export_group("Boss")
## A press shows the ear and "?" for this long; held past it, the boss turns (s).
@export var hint_time: float = 0.25
## A short press is a fake: the "?" stays this long (s).
@export var fake_time: float = 0.6
## A fake can come at most once in this many seconds.
@export var fake_cooldown: float = 2.0
## Shoulder turn before every look; never shorter, whatever the button does (s).
@export var turn_time: float = 0.6
## A look lasts at least this long, and at most this long while the button is held (s).
@export var look_min: float = 0.5
@export var look_max: float = 2.0
## Seconds into a look before the boss actually sees the cat (grace in the cat's favour).
@export var look_grace: float = 0.1
## Turning back (s).
@export var return_time: float = 0.3
## After a look, the boss cannot start another for this long (s).
@export var look_cooldown: float = 1.5
## Turns per day (coffee cups). Every turn costs one, even one called off.
@export var cups: int = 6

@export_group("Timesheet")
## Share of the quota at which each better verdict starts: quiet quitter,
## senior slacker (the quota: the cat wins), VP of naps, promoted.
@export var verdict_shares: PackedFloat32Array = PackedFloat32Array([0.5, 1.0, 1.3, 1.6])
## Bonus share of the score for a day with no warnings.
@export var spotless_share: float = 0.1
## Hour before which a firing is "before lunch".
@export var lunch_hour: int = 12

@export_group("Workday")
## Seconds from 09:00 to 18:00.
@export var day_length: float = 60.0
## Warnings before the cat is fired.
@export var strikes_to_fire: int = 3
## Freeze frame when caught, then the boss's lecture (s). The cat's button does nothing meanwhile.
@export var catch_freeze: float = 0.8
@export var lecture_time: float = 2.0
## Seconds with neither button pressed before an abandoned run ends.
@export var idle_limit: float = 20.0
## Longest step the game takes at once; a frame hitch is slowed down, never skipped.
@export var max_step: float = 0.05

@export_group("Screens")
## A screen takes a new press only after the button has been up this long (s).
@export var press_rest: float = 0.5
## The timesheet ignores the buttons for this long, so a press meant for the game does not skip it (s).
@export var result_lock: float = 1.0
## Stopping this close to being seen gets the big "PHEW!" (s).
@export var phew_margin: float = 0.25
## After one player joins, the other has this long to join before a bot takes the role (s).
@export var join_wait: float = 3.0
## Seconds without a change of the button before the name screen saves the letters shown.
@export var screen_idle_limit: float = 15.0
## Longest a name screen stays open whatever the button does (s).
@export var name_time_max: float = 60.0
## Name entry: a held button steps the letter this often (s).
@export var name_step: float = 0.14
## Name entry: a letter is set after the button has been up this long (s).
@export var name_lock: float = 1.2
## Longest the timesheet is shown.
@export var result_time: float = 6.0
## Longest the board is shown.
@export var board_time: float = 6.0
## Attract: seconds of the title, of the bots' day on its own, and of the board
## (skipped when nothing was scored today).
@export var attract_title_time: float = 7.0
@export var attract_demo_time: float = 8.0
@export var attract_board_time: float = 5.0


## Sets the workday length, with the quota and the cups that keep it as fair as
## the base day (docs/design.md): the same FUN per minute, and a cup more or
## less for every CUP_SECONDS.
func set_workday(seconds: float, base: Tuning) -> void:
	day_length = seconds
	quota = roundi(base.quota * seconds / base.day_length / 10.0) * 10
	cups = maxi(base.cups + roundi((seconds - base.day_length) / CUP_SECONDS), 1)
