class_name Tuning
extends Resource
## Every balance number in the game. The live values are in res://data/tuning.tres;
## the defaults here are the design's starting values (docs/design.md).

@export_group("Fun")
## FUN per second at ×1.
@export var fun_rate: float = 10.0
## Seconds of unbroken holding at which each multiplier starts.
@export var tier_starts: PackedFloat32Array = PackedFloat32Array([0.0, 1.5, 3.5, 6.0])
## Multiplier for each tier.
@export var tier_mults: PackedInt32Array = PackedInt32Array([1, 2, 3, 5])
## Bonus share of the pot for letting go at the very last moment of the boss's turn.
@export var close_call_bonus: float = 0.5

@export_group("Boss moves")
## Ear twitch and "?" before every move (s).
@export var hint_time: float = 0.5
## Shoulder turn length, and the hour from which each applies (towards evening it gets faster).
@export var turn_times: PackedFloat32Array = PackedFloat32Array([0.9, 0.75, 0.6])
@export var turn_from_hours: PackedInt32Array = PackedInt32Array([9, 13, 16])
## How long a glance looks at the cat (s).
@export var look_time: float = 1.2
## Turning back to the whiteboard (s).
@export var return_time: float = 0.3
## The fake's sneeze or yawn (s).
@export var sneeze_time: float = 0.8
## Step out: time away, the door handle turning, walking back.
@export var out_min: float = 4.0
@export var out_max: float = 6.0
@export var handle_time: float = 0.8
@export var step_return_time: float = 0.5
## Double take: pause between the looks, and the fast second turn (s).
@export var double_gap: float = 0.35
@export var double_turn: float = 0.6
## The stare's long look (s).
@export var stare_time: float = 3.0

@export_group("Boss schedule")
## The first move of every run: a glance starting at this second, with this slow turn.
@export var first_hint_at: float = 3.0
@export var first_turn: float = 1.4
## Seconds into a look before the boss actually sees the cat (grace in the player's favour).
@export var look_grace: float = 0.1
## Pause between moves: [min, max] at 09:00 and at 17:00, blended by the hour.
@export var pause_morning: Vector2 = Vector2(2.5, 4.5)
@export var pause_evening: Vector2 = Vector2(1.5, 3.5)
## Hour each move unlocks. Step out also comes once, always, at lunch.
@export var fake_from: int = 11
@export var lunch_hour: int = 12
@export var double_take_from: int = 13
@export var step_out_from: int = 14
@export var stare_from: int = 15
## Relative chance of each unlocked move: glance, fake, step out, double take, stare.
@export var move_weights: PackedInt32Array = PackedInt32Array([4, 2, 1, 2, 1])
## After a warning, this many turns are this much slower.
@export var mercy_turns: int = 2
@export var mercy_scale: float = 1.3

@export_group("Timesheet")
## FUN at which each better verdict starts: quiet quitter, senior slacker, VP of naps, promoted.
@export var verdict_scores: PackedInt32Array = PackedInt32Array([150, 500, 1000, 1500])
## Bonus share of the score for a day with no warnings.
@export var spotless_share: float = 0.1

@export_group("Workday")
## Seconds from 09:00 to 18:00.
@export var day_length: float = 81.0
## Warnings before the cat is fired.
@export var strikes_to_fire: int = 3
## Freeze frame when caught, then the boss's lecture (s). The button does nothing meanwhile.
@export var catch_freeze: float = 0.8
@export var lecture_time: float = 2.0
## Seconds with the button up before an abandoned run ends.
@export var idle_limit: float = 20.0
## Longest step the game takes at once; a frame hitch is slowed down, never skipped.
@export var max_step: float = 0.05

@export_group("Screens")
## A screen takes a new press only after the button has been up this long (s).
@export var press_rest: float = 0.5
## The timesheet ignores the button for this long, so a press meant for the game does not skip it (s).
@export var result_lock: float = 1.0
## A release this close to being seen gets the big "PHEW!" (s).
@export var phew_margin: float = 0.25
