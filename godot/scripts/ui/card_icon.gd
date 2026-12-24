extends Control
## Small procedural placeholder icon for a card, drawn in a 100x100 design space.
## icon_key picks the drawing: the method called _icon_<key>. Swap for real art later.

var icon_key: String = ""
var ink: Color = Color("#0B0620")
var paper: Color = Color("#FFFFFF")


func _draw() -> void:
	var u: float = minf(size.x, size.y) / 100.0
	var origin := Vector2((size.x - 100.0 * u) / 2.0, (size.y - 100.0 * u) / 2.0)
	draw_set_transform(origin, 0.0, Vector2(u, u))
	draw_circle(Vector2(50, 50), 48.0, paper)
	var method: String = "_icon_" + icon_key
	if has_method(method):
		call(method)
	else:
		draw_string(ThemeDB.fallback_font, Vector2(38, 68), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 60, ink)


# ---------------------------------------------------------------- helpers

func _rect(x: float, y: float, w: float, h: float, c: Color) -> void:
	draw_rect(Rect2(x, y, w, h), c)


func _circ(x: float, y: float, r: float, c: Color) -> void:
	draw_circle(Vector2(x, y), r, c)


func _line(x1: float, y1: float, x2: float, y2: float, w: float) -> void:
	draw_line(Vector2(x1, y1), Vector2(x2, y2), ink, w, true)


func _pline(x1: float, y1: float, x2: float, y2: float, w: float) -> void:
	draw_line(Vector2(x1, y1), Vector2(x2, y2), paper, w, true)


## flat = [x1, y1, x2, y2, ...]
func _poly(flat: Array, c: Color) -> void:
	var pts := PackedVector2Array()
	for i in range(0, flat.size(), 2):
		pts.append(Vector2(float(flat[i]), float(flat[i + 1])))
	draw_colored_polygon(pts, c)


# ---------------------------------------------------------------- red icons

func _icon_pickaxe() -> void:
	_line(32, 88, 62, 24, 9.0)
	_poly([18, 40, 62, 22, 90, 48, 62, 34], ink)


func _icon_pile() -> void:
	_rect(16, 64, 68, 18, ink)
	_rect(26, 46, 48, 18, ink)
	_rect(38, 28, 24, 18, ink)
	_pline(16, 64, 84, 64, 3.0)
	_pline(26, 46, 74, 46, 3.0)


func _icon_boulder() -> void:
	_circ(50, 58, 30, ink)
	_pline(40, 38, 52, 54, 4.0)
	_pline(52, 54, 46, 72, 4.0)
	_circ(22, 22, 7, ink)
	_circ(78, 16, 6, ink)
	_circ(86, 34, 5, ink)


func _icon_skull() -> void:
	_circ(50, 44, 28, ink)
	_rect(34, 60, 32, 22, ink)
	_circ(39, 44, 8, paper)
	_circ(61, 44, 8, paper)
	_rect(47, 56, 6, 8, paper)
	_pline(42, 72, 42, 82, 3.0)
	_pline(50, 72, 50, 82, 3.0)
	_pline(58, 72, 58, 82, 3.0)


func _icon_wall() -> void:
	_rect(12, 36, 76, 54, ink)
	_rect(12, 24, 16, 12, ink)
	_rect(42, 24, 16, 12, ink)
	_rect(72, 24, 16, 12, ink)
	_pline(12, 52, 88, 52, 3.0)
	_pline(12, 68, 88, 68, 3.0)
	_pline(12, 82, 88, 82, 3.0)
	_pline(40, 36, 40, 52, 3.0)
	_pline(64, 52, 64, 68, 3.0)
	_pline(30, 68, 30, 82, 3.0)
	_pline(54, 82, 54, 90, 3.0)


func _icon_castle() -> void:
	_rect(24, 42, 52, 48, ink)
	_rect(12, 22, 24, 68, ink)
	_rect(64, 22, 24, 68, ink)
	_rect(12, 14, 8, 8, ink)
	_rect(28, 14, 8, 8, ink)
	_rect(64, 14, 8, 8, ink)
	_rect(80, 14, 8, 8, ink)
	_rect(42, 62, 16, 28, paper)


func _icon_hammer() -> void:
	_line(30, 88, 62, 42, 9.0)
	_poly([40, 22, 84, 28, 80, 50, 36, 44], ink)


func _icon_bricks() -> void:
	_rect(10, 22, 38, 18, ink)
	_rect(52, 22, 38, 18, ink)
	_rect(28, 44, 38, 18, ink)
	_rect(6, 44, 18, 18, ink)
	_rect(70, 44, 24, 18, ink)
	_rect(10, 66, 38, 18, ink)
	_rect(52, 66, 38, 18, ink)


func _icon_shield() -> void:
	_poly([20, 18, 80, 18, 80, 54, 50, 90, 20, 54], ink)
	_poly([30, 28, 70, 28, 70, 52, 50, 76, 30, 52], paper)
	_line(50, 30, 50, 70, 5.0)
	_line(34, 46, 66, 46, 5.0)


func _icon_bag() -> void:
	_circ(50, 64, 28, ink)
	_rect(40, 26, 20, 16, ink)
	_pline(36, 40, 64, 40, 4.0)
	_circ(50, 66, 10, paper)


func _icon_bomb() -> void:
	_circ(44, 62, 28, ink)
	_line(62, 42, 78, 26, 6.0)
	_circ(82, 22, 7, ink)
	_circ(34, 52, 6, paper)


func _icon_anvil() -> void:
	_rect(16, 28, 62, 20, ink)
	_poly([78, 30, 96, 38, 78, 46], ink)
	_rect(36, 48, 28, 18, ink)
	_rect(24, 66, 52, 16, ink)


# ---------------------------------------------------------------- blue icons

func _icon_orb() -> void:
	_circ(50, 50, 34, ink)
	_circ(38, 38, 9, paper)
	_rect(30, 86, 40, 8, ink)


func _icon_shard() -> void:
	_poly([50, 10, 76, 50, 50, 90, 24, 50], ink)
	_pline(24, 50, 76, 50, 3.0)
	_pline(50, 50, 50, 90, 3.0)


func _icon_bolt() -> void:
	_poly([60, 8, 28, 56, 48, 56, 40, 92, 74, 42, 54, 42], ink)


func _icon_moon() -> void:
	_circ(46, 50, 36, ink)
	_circ(62, 42, 30, paper)
	_circ(80, 24, 3, ink)
	_circ(86, 58, 3, ink)


func _icon_spire() -> void:
	_rect(38, 38, 24, 52, ink)
	_poly([30, 38, 50, 8, 70, 38], ink)
	_rect(46, 52, 8, 16, paper)


func _icon_tower() -> void:
	_rect(30, 34, 40, 56, ink)
	for x in [30.0, 45.0, 60.0]:
		_rect(x, 22, 10, 12, ink)
	_rect(46, 50, 8, 18, paper)
	_rect(42, 72, 16, 18, paper)


func _icon_lance() -> void:
	_line(20, 84, 72, 30, 7.0)
	_poly([62, 22, 92, 8, 78, 38], ink)
	_circ(18, 86, 7, ink)


func _icon_crystal() -> void:
	_poly([50, 8, 80, 28, 80, 70, 50, 92, 20, 70, 20, 28], ink)
	_pline(20, 28, 50, 50, 3.0)
	_pline(80, 28, 50, 50, 3.0)
	_pline(50, 50, 50, 92, 3.0)


func _icon_echo() -> void:
	_circ(50, 50, 10, ink)
	draw_arc(Vector2(50, 50), 26.0, 0.0, TAU, 32, ink, 7.0, true)
	draw_arc(Vector2(50, 50), 41.0, 0.0, TAU, 40, ink, 6.0, true)


func _icon_star() -> void:
	var pts := PackedVector2Array()
	for i in 10:
		var r: float = 44.0 if i % 2 == 0 else 19.0
		var a: float = -PI / 2.0 + float(i) * PI / 5.0
		pts.append(Vector2(50.0 + cos(a) * r, 52.0 + sin(a) * r))
	draw_colored_polygon(pts, ink)


func _icon_eye() -> void:
	var lens := PackedVector2Array()
	for i in 17:
		var x: float = 8.0 + float(i) * 5.0
		var t: float = (x - 50.0) / 42.0
		lens.append(Vector2(x, 52.0 - 28.0 * (1.0 - t * t)))
	for i in range(15, 0, -1):
		var x2: float = 8.0 + float(i) * 5.0
		var t2: float = (x2 - 50.0) / 42.0
		lens.append(Vector2(x2, 52.0 + 28.0 * (1.0 - t2 * t2)))
	draw_colored_polygon(lens, ink)
	_circ(50, 52, 15, paper)
	_circ(50, 52, 8, ink)


func _icon_flame() -> void:
	_poly([50, 6, 72, 36, 80, 62, 62, 90, 38, 90, 20, 62, 32, 36, 42, 50], ink)
	_poly([50, 50, 62, 68, 56, 84, 44, 84, 38, 68], paper)


# ---------------------------------------------------------------- green icons

func _icon_tent() -> void:
	_poly([8, 86, 50, 16, 92, 86], ink)
	_poly([40, 86, 50, 54, 60, 86], paper)
	_line(50, 16, 50, 6, 4.0)


func _icon_flag() -> void:
	_line(28, 92, 28, 10, 6.0)
	_poly([28, 12, 86, 30, 28, 52], ink)


func _arrow(ox: float, oy: float) -> void:
	_line(14 + ox, 86 + oy, 76 + ox, 24 + oy, 6.0)
	_poly([88 + ox, 12 + oy, 64 + ox, 18 + oy, 82 + ox, 36 + oy], ink)
	_line(14 + ox, 86 + oy, 14 + ox, 72 + oy, 5.0)
	_line(14 + ox, 86 + oy, 28 + ox, 86 + oy, 5.0)


func _icon_arrows() -> void:
	_arrow(-10.0, -4.0)
	_arrow(8.0, 8.0)


func _icon_catapult() -> void:
	_rect(8, 90, 84, 6, ink)
	_poly([8, 90, 34, 60, 62, 90], ink)
	_line(22, 80, 72, 28, 8.0)
	_circ(78, 20, 11, ink)


func _icon_spear() -> void:
	for s in [[26.0, 26.0], [50.0, 8.0], [74.0, 26.0]]:
		var x: float = s[0]
		var top: float = s[1]
		_line(x, 94, x, top + 22.0, 5.0)
		_poly([x, top, x + 11.0, top + 24.0, x - 11.0, top + 24.0], ink)


func _icon_dagger() -> void:
	_poly([50, 6, 63, 58, 37, 58], ink)
	_rect(26, 58, 48, 9, ink)
	_rect(45, 67, 10, 22, ink)
	_circ(50, 92, 6, ink)


func _icon_fist() -> void:
	_rect(26, 46, 48, 36, ink)
	_rect(26, 28, 11, 22, ink)
	_rect(39, 22, 11, 28, ink)
	_rect(52, 22, 11, 28, ink)
	_rect(65, 28, 11, 22, ink)
	_rect(14, 50, 16, 12, ink)
	_rect(30, 82, 40, 10, ink)
	_pline(38, 28, 38, 46, 3.0)
	_pline(51, 24, 51, 46, 3.0)
	_pline(64, 28, 64, 46, 3.0)


func _icon_ram() -> void:
	_rect(6, 46, 64, 16, ink)
	_circ(76, 54, 12, ink)
	_line(20, 62, 14, 84, 5.0)
	_line(50, 62, 56, 84, 5.0)
	_circ(14, 86, 8, ink)
	_circ(56, 86, 8, ink)
	_rect(86, 20, 10, 60, ink)


func _icon_sword() -> void:
	_line(22, 78, 76, 24, 9.0)
	_line(22, 54, 46, 78, 8.0)
	_circ(15, 85, 6, ink)
	_poly([72, 28, 92, 8, 80, 38], ink)


func _icon_axe() -> void:
	_line(30, 92, 66, 22, 8.0)
	_poly([52, 12, 88, 22, 84, 52, 60, 44], ink)


# ---------------------------------------------------------------- special icons

func _icon_sun() -> void:
	_circ(50, 50, 18, ink)
	for i in 8:
		var a: float = TAU * float(i) / 8.0
		_line(50.0 + cos(a) * 27.0, 50.0 + sin(a) * 27.0, 50.0 + cos(a) * 41.0, 50.0 + sin(a) * 41.0, 6.0)


func _icon_curse() -> void:
	_circ(50, 50, 32, ink)
	_circ(50, 50, 22, paper)
	_circ(50, 50, 7, ink)
	_line(26, 74, 74, 26, 9.0)
