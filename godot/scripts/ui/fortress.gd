extends Control
## Draws one player's tower and wall as blocks whose heights follow the values.
## The shown heights slide toward the real values, so changes are visible.

const FULL_HEIGHT_PX := 392.0  # height of a bar at max_units
const TOWER_W := 130.0
const WALL_W := 64.0
const GAP := 14.0
const SLIDE_SPEED := 30.0  # units per second

const OUTLINE := Color("#0B0620")
const g_COLOR := Color("#3DDC84")
const WALL_COLOR := Color("#FFD400")
const BRICK_LINE := Color("#B38F00")
const WINDOW_COLOR := Color("#0B0620")

## true: the wall stands to the right of the tower (the player's side).
var facing_right: bool = true
var body_color: Color = Color("#FF7A1A")
var roof_color: Color = Color("#FF2D55")

## Value that fills the bar. Set from the inn's tower win value so tall goals still fit.
var max_units: float = 56.0
var tower_target: float = 0.0
var wall_target: float = 0.0
var tower_shown: float = 0.0
var wall_shown: float = 0.0


func set_values(tower: int, wall: int, instant: bool = false) -> void:
	tower_target = float(tower)
	wall_target = float(wall)
	if instant:
		tower_shown = tower_target
		wall_shown = wall_target
	queue_redraw()


func _process(delta: float) -> void:
	var changed: bool = false
	if tower_shown != tower_target:
		tower_shown = move_toward(tower_shown, tower_target, delta * SLIDE_SPEED)
		changed = true
	if wall_shown != wall_target:
		wall_shown = move_toward(wall_shown, wall_target, delta * SLIDE_SPEED)
		changed = true
	if changed:
		queue_redraw()


func _draw() -> void:
	var font: Font = ThemeDB.fallback_font
	var g: float = size.y - 70.0  # ground line
	var px_per_unit: float = FULL_HEIGHT_PX / max_units
	var tower_h: float = clampf(tower_shown, 0.0, max_units) * px_per_unit
	var wall_h: float = clampf(wall_shown, 0.0, max_units) * px_per_unit

	var tower_x: float
	var wall_x: float
	if facing_right:
		tower_x = 20.0
		wall_x = tower_x + TOWER_W + GAP
	else:
		tower_x = size.x - 20.0 - TOWER_W
		wall_x = tower_x - GAP - WALL_W

	# ground
	draw_rect(Rect2(0.0, g, size.x, 14.0), g_COLOR)
	draw_rect(Rect2(0.0, g, size.x, 14.0), OUTLINE, false, 3.0)

	# wall
	if wall_h > 0.5:
		var wtop: float = g - wall_h
		draw_rect(Rect2(wall_x, wtop, WALL_W, wall_h), WALL_COLOR)
		var by: float = g - 18.0
		var row: int = 0
		while by > wtop:
			draw_line(Vector2(wall_x, by), Vector2(wall_x + WALL_W, by), BRICK_LINE, 3.0)
			var off: float = 16.0 if row % 2 == 0 else 40.0
			var vy2: float = minf(by + 18.0, g)
			draw_line(Vector2(wall_x + off, by), Vector2(wall_x + off, vy2), BRICK_LINE, 3.0)
			by -= 18.0
			row += 1
		draw_rect(Rect2(wall_x, wtop, WALL_W, wall_h), OUTLINE, false, 4.0)

	# tower
	if tower_h > 0.5:
		var top: float = g - tower_h
		draw_rect(Rect2(tower_x, top, TOWER_W, tower_h), body_color)
		var wy: float = top + 34.0
		while wy < g - 50.0:
			draw_rect(Rect2(tower_x + TOWER_W / 2.0 - 9.0, wy, 18.0, 38.0), WINDOW_COLOR)
			wy += 120.0
		draw_rect(Rect2(tower_x, top, TOWER_W, tower_h), OUTLINE, false, 4.0)
		for i in 3:
			var mx: float = tower_x + float(i) * (TOWER_W - 30.0) / 2.0
			draw_rect(Rect2(mx, top - 20.0, 30.0, 20.0), body_color)
			draw_rect(Rect2(mx, top - 20.0, 30.0, 20.0), OUTLINE, false, 4.0)
		var roof := PackedVector2Array([
			Vector2(tower_x - 8.0, top - 20.0),
			Vector2(tower_x + TOWER_W / 2.0, top - 78.0),
			Vector2(tower_x + TOWER_W + 8.0, top - 20.0),
		])
		draw_colored_polygon(roof, roof_color)
		draw_polyline(PackedVector2Array([roof[0], roof[1], roof[2], roof[0]]), OUTLINE, 4.0)

	# value labels under the ground
	draw_string(font, Vector2(tower_x, g + 50.0), str(int(tower_target)),
		HORIZONTAL_ALIGNMENT_CENTER, TOWER_W, 38, Color.WHITE)
	draw_string(font, Vector2(wall_x - 10.0, g + 50.0), str(int(wall_target)),
		HORIZONTAL_ALIGNMENT_CENTER, WALL_W + 20.0, 38, WALL_COLOR)
