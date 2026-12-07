extends Node2D
## Placeholder start screen. Replace with the real game.

const BG := Color("#9ad1c9")

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, Vector2(320, 180)), BG)
	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(0, 92), "Busy Cat", HORIZONTAL_ALIGNMENT_CENTER, 320, 16, Color.BLACK)
