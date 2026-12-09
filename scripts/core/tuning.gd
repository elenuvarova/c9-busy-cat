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
