class_name BossMove
extends RefCounted
## The boss's phases. HINT (ear and "?") starts every press; a short press
## becomes a FAKE, a long one a TURN. Only TURN is the "for sure" tell, and it
## always lasts the full turn time. The boss sees the cat only in LOOK.

enum Phase { AWAY, HINT, TURN, LOOK, RETURN, LECTURE, FAKE }
