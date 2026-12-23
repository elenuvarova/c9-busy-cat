class_name Juice
extends Object
## Pure motion helpers for game feel: a screen jolt, pops and easing.
## No nodes, so they are easy to test.

## Screen jolt for a trauma level 0..1: down at once, then one slide back. A room that
## trembles seven times a second flashes under WCAG 2.3.1: every edge goes light and dark.
static func jolt(trauma: float, max_offset := 3.0) -> Vector2:
	var k := clampf(trauma, 0.0, 1.0)
	return Vector2(0.5, 1.0) * (max_offset * k * k)


## Trauma after `dt` seconds of decay.
static func decay(trauma: float, dt: float, per_second := 3.0) -> float:
	return maxf(0.0, trauma - per_second * dt)


## Scale of a rubber stamp coming down on the paper: from large to 1, with no bounce.
static func press(t: float) -> float:
	return 1.0 + 0.4 * pow(1.0 - clampf(t, 0.0, 1.0), 2.0)


## Pop-in scale for text and stickers: overshoots, then settles at 1.
static func pop(t: float) -> float:
	var x := clampf(t, 0.0, 1.0)
	if x >= 1.0:
		return 1.0
	return 1.0 + 2.2 * pow(1.0 - x, 2.0) * sin(x * PI * 1.5) - pow(1.0 - x, 3.0)


## Ease out: fast start, soft end.
static func ease_out(t: float) -> float:
	var x := clampf(t, 0.0, 1.0)
	return 1.0 - pow(1.0 - x, 3.0)
