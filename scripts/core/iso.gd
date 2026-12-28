class_name Iso
## Grid space <-> isometric screen space. One tile is 64x32 pixels.


static func to_screen(w: Vector2) -> Vector2:
	return Vector2((w.x - w.y) * 32.0, (w.x + w.y) * 16.0)


static func to_world(s: Vector2) -> Vector2:
	return Vector2(s.x / 64.0 + s.y / 32.0, s.y / 32.0 - s.x / 64.0)


## Sprite row (0 = screen east, clockwise) for a direction given in grid space.
static func direction(w: Vector2, fallback: int = 2) -> int:
	var s := to_screen(w)
	if s.length_squared() < 0.0001:
		return fallback
	return posmod(roundi(s.angle() / (PI / 4.0)), 8)
