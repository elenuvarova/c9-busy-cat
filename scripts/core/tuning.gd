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
