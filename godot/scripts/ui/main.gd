extends Control
## UI layer. Contains no game rules: it only displays GameState and forwards clicks.
## The whole interface is built in code so there is no scene layout to maintain.
##
## Two layouts, chosen by the window shape and rebuilt when the window rotates:
##  - landscape: resource column | fortress | centre (recent plays, log) | fortress |
##    resource column, with the hand in one row along the bottom.
##  - portrait (phones): resource row, fortresses with the centre between them,
##    resource row, buttons, and the hand as a 3x2 grid.

const DataLoader = preload("res://scripts/logic/data_loader.gd")
const InnDB = preload("res://scripts/logic/inn_db.gd")
const CardDB = preload("res://scripts/logic/card_db.gd")
const GameState = preload("res://scripts/logic/game_state.gd")
const RandomAI = preload("res://scripts/logic/random_ai.gd")
const Fortress = preload("res://scripts/ui/fortress.gd")
const CardIcon = preload("res://scripts/ui/card_icon.gd")

const LANDSCAPE_BASE := Vector2i(1920, 1080)
const PORTRAIT_BASE := Vector2i(1080, 1920)

const BG_COLOR := Color("#12072B")
const STAGE_COLOR := Color("#2A0F66")
const TEXT_DARK := Color("#0B0620")
const NAME_COLOR := Color("#FFD400")
const ENEMY_COLOR := Color("#19D3FF")
const RES_COLORS := {
	"red": Color("#FF2D55"),
	"blue": Color("#1E88FF"),
	"green": Color("#21D45B"),
}
const RES_NAMES := {"red": "STONE", "blue": "MANA", "green": "TROOPS"}
const ENEMY_DELAY := 0.9

var db
var cfg: Dictionary
var state
var ai
var inn_db
var inn_rng := RandomNumberGenerator.new()
var current_inn: Dictionary = {}
var inn_label: Label
var inn_panel: Control

var selected: int = -1
var game_id: int = 0

# Layout settings, set by _apply_orientation_settings()
var portrait: bool = false
var card_size: Vector2 = Vector2(280, 340)
var compact_size: Vector2 = Vector2(200, 250)
var history_shown: int = 3
var log_lines: int = 5

var ui_root: Control
var res_labels: Array = [{}, {}]
var fortresses: Array = [null, null]
var history_box: HBoxContainer
var turn_label: Label
var log_label: Label
var hand_box: Container
var preview: Control


func _ready() -> void:
	db = CardDB.new()
	cfg = DataLoader.load_json("res://data/config.json")
	ai = RandomAI.new()
	inn_db = InnDB.new()
	inn_rng.randomize()
	portrait = _is_portrait()
	_apply_orientation_settings()
	_build_ui()
	_start_game()
	get_window().size_changed.connect(_on_window_resized)


# ---------------------------------------------------------------- orientation

func _is_portrait() -> bool:
	var s: Vector2i = get_window().size
	return s.y > s.x


func _apply_orientation_settings() -> void:
	var w: Window = get_window()
	w.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	w.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	if portrait:
		w.content_scale_size = PORTRAIT_BASE
		card_size = Vector2(330, 400)
		compact_size = Vector2(230, 290)
		history_shown = 2
		log_lines = 2
	else:
		w.content_scale_size = LANDSCAPE_BASE
		card_size = Vector2(280, 340)
		compact_size = Vector2(200, 250)
		history_shown = 3
		log_lines = 5


func _on_window_resized() -> void:
	var p: bool = _is_portrait()
	if p == portrait:
		return
	portrait = p
	_apply_orientation_settings()
	if ui_root != null:
		remove_child(ui_root)
		ui_root.queue_free()
	res_labels = [{}, {}]
	fortresses = [null, null]
	inn_panel = null
	preview = null
	selected = -1
	_build_ui()
	if state != null:
		_refresh(true)


# ---------------------------------------------------------------- UI building

func _build_ui() -> void:
	ui_root = Control.new()
	add_child(ui_root)
	ui_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var bg := ColorRect.new()
	bg.color = BG_COLOR
	ui_root.add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var margin := MarginContainer.new()
	ui_root.add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var edge: int = 20 if portrait else 28
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, edge)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12 if portrait else 14)
	margin.add_child(vbox)

	if portrait:
		_build_portrait(vbox)
	else:
		_build_landscape(vbox)


func _make_stage() -> PanelContainer:
	var stage := PanelContainer.new()
	stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage.add_theme_stylebox_override("panel", _panel_style(STAGE_COLOR, 24, 14))
	return stage


func _build_landscape(vbox: VBoxContainer) -> void:
	var stage := _make_stage()
	vbox.add_child(stage)

	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 20)
	stage.add_child(top_row)

	top_row.add_child(_make_resource_column(0))
	fortresses[0] = _make_fortress(0)
	top_row.add_child(fortresses[0])
	top_row.add_child(_make_center())
	fortresses[1] = _make_fortress(1)
	top_row.add_child(fortresses[1])
	top_row.add_child(_make_resource_column(1))

	vbox.add_child(_make_actions_row())

	var hbox := HBoxContainer.new()
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.add_theme_constant_override("separation", 14)
	hand_box = hbox
	vbox.add_child(hand_box)


func _build_portrait(vbox: VBoxContainer) -> void:
	vbox.add_child(_make_resource_row(1))

	var stage := _make_stage()
	vbox.add_child(stage)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	stage.add_child(row)
	fortresses[0] = _make_fortress(0)
	row.add_child(fortresses[0])
	row.add_child(_make_center())
	fortresses[1] = _make_fortress(1)
	row.add_child(fortresses[1])

	vbox.add_child(_make_resource_row(0))
	vbox.add_child(_make_actions_row())

	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	hand_box = grid
	vbox.add_child(hand_box)


func _make_actions_row() -> HBoxContainer:
	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.add_theme_constant_override("separation", 24 if not portrait else 16)
	var bw: float = 330.0 if portrait else 240.0

	var new_btn := _make_action_button("NEW GAME", Color("#B14DFF"), bw)
	new_btn.pressed.connect(_start_game)
	actions.add_child(new_btn)

	var inn_btn := _make_action_button("INN INFO", Color("#FFD400"), bw)
	inn_btn.pressed.connect(_toggle_inn_panel)
	actions.add_child(inn_btn)
	return actions


func _make_fortress(pi: int) -> Control:
	var f := Fortress.new()
	f.custom_minimum_size = Vector2(270 if portrait else 300, 560 if portrait else 540)
	f.size_flags_vertical = Control.SIZE_SHRINK_END
	f.facing_right = (pi == 0)
	f.body_color = Color("#FF7A1A") if pi == 0 else ENEMY_COLOR
	f.roof_color = Color("#FF2D55") if pi == 0 else Color("#7B2CFF")
	return f


## Landscape: a tall column of three resource boxes beside the fortress.
func _make_resource_column(pi: int) -> VBoxContainer:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	col.add_child(_label(GameState.PLAYER_NAMES[pi].to_upper(), 30, _side_color(pi)))

	var refs := {}
	for c in GameState.COLORS:
		var box := PanelContainer.new()
		box.custom_minimum_size = Vector2(230, 160)
		box.add_theme_stylebox_override("panel", _res_style(RES_COLORS[c]))
		col.add_child(box)

		var inner := VBoxContainer.new()
		inner.add_theme_constant_override("separation", 0)
		box.add_child(inner)

		inner.add_child(_label(RES_NAMES[c], 22, TEXT_DARK))
		var gen_l := _gen_label(58)
		inner.add_child(gen_l)
		var stock_l := _label("Stock 0", 30, TEXT_DARK)
		inner.add_child(stock_l)
		refs[c] = {"gen": gen_l, "stock": stock_l}
	res_labels[pi] = refs
	return col


## Portrait: a wide row of three resource boxes above or below the fortresses.
func _make_resource_row(pi: int) -> VBoxContainer:
	var wrap := VBoxContainer.new()
	wrap.add_theme_constant_override("separation", 6)
	wrap.add_child(_label(GameState.PLAYER_NAMES[pi].to_upper(), 28, _side_color(pi)))

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	wrap.add_child(row)

	var refs := {}
	for c in GameState.COLORS:
		var box := PanelContainer.new()
		box.custom_minimum_size = Vector2(0, 120)
		box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		box.add_theme_stylebox_override("panel", _res_style(RES_COLORS[c]))
		row.add_child(box)

		var inner := HBoxContainer.new()
		inner.alignment = BoxContainer.ALIGNMENT_CENTER
		inner.add_theme_constant_override("separation", 12)
		box.add_child(inner)

		var gen_l := _gen_label(64)
		inner.add_child(gen_l)
		var side := VBoxContainer.new()
		side.add_theme_constant_override("separation", 0)
		inner.add_child(side)
		side.add_child(_label(RES_NAMES[c], 26, TEXT_DARK))
		var stock_l := _label("Stock 0", 32, TEXT_DARK)
		side.add_child(stock_l)
		refs[c] = {"gen": gen_l, "stock": stock_l}
	res_labels[pi] = refs
	return wrap


func _gen_label(font_size: int) -> Label:
	var gen_l := _label("+0", font_size, Color.WHITE)
	gen_l.add_theme_color_override("font_outline_color", TEXT_DARK)
	gen_l.add_theme_constant_override("outline_size", 10)
	return gen_l


func _side_color(pi: int) -> Color:
	return NAME_COLOR if pi == 0 else ENEMY_COLOR


func _make_center() -> VBoxContainer:
	var center := VBoxContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.add_theme_constant_override("separation", 10)

	inn_label = _label("", 30 if portrait else 28, ENEMY_COLOR)
	center.add_child(inn_label)

	history_box = HBoxContainer.new()
	history_box.alignment = BoxContainer.ALIGNMENT_CENTER
	history_box.add_theme_constant_override("separation", 10)
	history_box.custom_minimum_size = Vector2(0, 330 if portrait else 285)
	center.add_child(history_box)

	turn_label = _label("", 36 if portrait else 38, NAME_COLOR)
	turn_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	center.add_child(turn_label)

	log_label = _label("", 24 if portrait else 20, Color("#D8C8FF"))
	log_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	log_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	center.add_child(log_label)
	return center


## Picks a size by layout: first value for landscape, second for portrait.
func _px(landscape_value: int, portrait_value: int) -> int:
	return portrait_value if portrait else landscape_value


func _label(text: String, font_size: int, col: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", col)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


func _panel_style(col: Color, radius: int, margin: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(margin)
	return sb


func _res_style(col: Color) -> StyleBoxFlat:
	var sb := _panel_style(col, 16, 10)
	sb.set_border_width_all(4)
	sb.border_color = col.darkened(0.5)
	return sb


func _make_action_button(label: String, col: Color, width: float) -> Button:
	var b := Button.new()
	b.text = label
	b.custom_minimum_size = Vector2(width, 70 if portrait else 60)
	b.add_theme_font_size_override("font_size", 36 if portrait else 28)
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_disabled_color"]:
		b.add_theme_color_override(k, TEXT_DARK)
	b.add_theme_stylebox_override("normal", _button_style(col))
	b.add_theme_stylebox_override("hover", _button_style(col.lightened(0.15)))
	b.add_theme_stylebox_override("pressed", _button_style(col.darkened(0.15)))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.add_theme_stylebox_override("disabled", _button_style(col.darkened(0.55)))
	return b


func _button_style(col: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.set_corner_radius_all(12)
	return sb


func _card_style(col: Color, is_selected: bool, hover: bool) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = col.lightened(0.10) if hover else col
	sb.set_corner_radius_all(18)
	sb.set_border_width_all(8 if is_selected else 3)
	sb.border_color = Color.WHITE if is_selected else col.darkened(0.5)
	return sb


## One card: name, icon, effect text, cost. Used for the hand (full size) and the
## recent-plays strip (compact).
func _make_card(id: String, compact: bool, is_selected: bool, k: float = 1.0) -> Button:
	var card: Dictionary = db.get_card(id)
	var col: Color = RES_COLORS[str(card["color"])]
	var text: String = db.describe(id)
	var long_text: bool = text.length() > 45

	var b := Button.new()
	b.custom_minimum_size = (compact_size if compact else card_size) * k
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_stylebox_override("normal", _card_style(col, is_selected, false))
	b.add_theme_stylebox_override("hover", _card_style(col, is_selected, true))
	b.add_theme_stylebox_override("pressed", _card_style(col, true, true))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.add_theme_stylebox_override("disabled", _card_style(col, is_selected, false))

	var mc := MarginContainer.new()
	mc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "right", "top", "bottom"]:
		mc.add_theme_constant_override("margin_" + side, int(10 * k))
	b.add_child(mc)
	mc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var vb := VBoxContainer.new()
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_theme_constant_override("separation", int(6 * k))
	mc.add_child(vb)

	var name_px: int = _px(17, 22) if compact else _px(24, 30)
	vb.add_child(_label(str(card["name"]), int(name_px * k), TEXT_DARK))

	var icon := CardIcon.new()
	icon.icon_key = str(card["icon"])
	icon.ink = TEXT_DARK
	icon.paper = col.lightened(0.55)
	var icon_px: int
	if compact:
		icon_px = _px(56, 60) if long_text else _px(72, 80)
	else:
		icon_px = _px(88, 84) if long_text else _px(112, 112)
	icon.custom_minimum_size = Vector2(icon_px, icon_px) * k
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(icon)

	var desc_px: int
	if compact:
		desc_px = _px(12, 14) if long_text else _px(14, 18)
	else:
		desc_px = _px(17, 26) if long_text else _px(20, 30)
	var desc := _label(text, int(desc_px * k), TEXT_DARK)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	desc.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	vb.add_child(desc)

	var badge := PanelContainer.new()
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	badge.add_theme_stylebox_override("panel", _panel_style(TEXT_DARK, 20, 6))
	var cost_l := _label(str(int(card["cost"])), int((_px(16, 20) if compact else _px(26, 34)) * k), col.lightened(0.4))
	cost_l.custom_minimum_size = Vector2((_px(26, 32) if compact else _px(40, 52)) * k, 0)
	badge.add_child(cost_l)
	vb.add_child(badge)
	return b


func _make_history_entry(entry: Dictionary, is_latest: bool) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	var who: int = int(entry["who"])
	var verb: String = "discarded" if entry["discarded"] else "played"
	v.add_child(_label("%s %s" % [GameState.PLAYER_NAMES[who], verb], _px(20, 22), _side_color(who)))
	var card := _make_card(str(entry["id"]), true, false)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if entry["discarded"]:
		card.modulate = Color(1, 1, 1, 0.55)
	v.add_child(card)
	v.modulate = Color(1, 1, 1, 1.0 if is_latest else 0.7)
	return v


# ------------------------------------------------------------------ flow

func _start_game() -> void:
	game_id += 1
	current_inn = inn_db.pick_random(inn_rng, str(current_inn.get("id", "")))
	state = GameState.new(db, cfg)
	state.inn = current_inn
	state.setup()
	_close_inn_panel()
	_close_preview()
	selected = -1
	_refresh(true)


func _on_card_pressed(i: int) -> void:
	if state.winner != -1 or state.current != 0:
		return
	selected = i
	_refresh()
	_open_preview()


func _play_selected() -> void:
	if selected < 0 or not state.can_afford(0, selected):
		return
	var idx: int = selected
	selected = -1
	_close_preview()
	if state.play_card(idx):
		_after_player_action()
	else:
		_refresh()


func _discard_selected() -> void:
	if selected < 0:
		return
	var idx: int = selected
	selected = -1
	_close_preview()
	if state.discard_card(idx):
		_after_player_action()
	else:
		_refresh()


func _after_player_action() -> void:
	_refresh()
	if state.winner == -1 and state.current == 1:
		_run_enemy_turn()


func _run_enemy_turn() -> void:
	var my_game: int = game_id
	while my_game == game_id and state.winner == -1 and state.current == 1:
		await get_tree().create_timer(ENEMY_DELAY).timeout
		if my_game != game_id:
			return
		ai.act(state)
		_refresh()


# ---------------------------------------------------------------- display

func _clear_children(node: Node) -> void:
	for child in node.get_children():
		node.remove_child(child)
		child.queue_free()


func _refresh(instant: bool = false) -> void:
	for pi in 2:
		var p: Dictionary = state.players[pi]
		fortresses[pi].set_values(int(p["tower"]), int(p["wall"]), instant)
		for c in GameState.COLORS:
			var refs: Dictionary = res_labels[pi][c]
			refs["gen"].text = "+%d" % int(p["gen"][c])
			refs["stock"].text = "Stock %d" % int(p["stock"][c])

	inn_label.text = str(current_inn.get("name", ""))

	if state.winner == 0:
		turn_label.text = "YOU WIN!  %s" % state.win_reason
	elif state.winner == 1:
		turn_label.text = "YOU LOSE.  %s" % state.win_reason
	elif state.current == 0:
		turn_label.text = "Your turn: tap a card"
	else:
		turn_label.text = "Enemy turn..."

	var lines: Array = state.event_log.slice(maxi(0, state.event_log.size() - log_lines))
	log_label.text = "\n".join(lines)

	_clear_children(history_box)
	var history: Array = state.play_history
	var first: int = maxi(0, history.size() - history_shown)
	for i in range(first, history.size()):
		history_box.add_child(_make_history_entry(history[i], i == history.size() - 1))

	_clear_children(hand_box)
	var hand: Array = state.players[0]["hand"]
	for i in hand.size():
		var b := _make_card(str(hand[i]), false, i == selected)
		if not state.can_afford(0, i):
			b.modulate = Color(1, 1, 1, 0.45)
		b.pressed.connect(_on_card_pressed.bind(i))
		hand_box.add_child(b)



# ------------------------------------------------------------------ inn info panel

func _close_inn_panel() -> void:
	if inn_panel != null and is_instance_valid(inn_panel):
		inn_panel.queue_free()
	inn_panel = null


func _toggle_inn_panel() -> void:
	if inn_panel != null and is_instance_valid(inn_panel):
		_close_inn_panel()
		return
	if current_inn.is_empty():
		return
	inn_panel = Control.new()
	ui_root.add_child(inn_panel)
	inn_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.0, 0.1, 0.8)
	inn_panel.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed:
			_close_inn_panel())

	var center := CenterContainer.new()
	inn_panel.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(960 if portrait else 820, 0)
	panel.add_theme_stylebox_override("panel", _panel_style(STAGE_COLOR, 24, 36))
	center.add_child(panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 18)
	panel.add_child(v)

	var title := _label(str(current_inn["name"]), _px(46, 56), NAME_COLOR)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)
	var blurb := _label(str(current_inn["blurb"]), _px(26, 32), Color("#D8C8FF"))
	blurb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	blurb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(blurb)

	var fs: int = _px(32, 40)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 40)
	grid.add_theme_constant_override("v_separation", 12)
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(grid)
	grid.add_child(_label("", fs, Color.WHITE))
	grid.add_child(_label("Generator", fs, Color.WHITE))
	grid.add_child(_label("Stockpile", fs, Color.WHITE))
	for c in GameState.COLORS:
		grid.add_child(_label(str(RES_NAMES[c]), fs, RES_COLORS[c]))
		grid.add_child(_label("+%d" % int(current_inn["gen"][c]), fs, Color.WHITE))
		grid.add_child(_label("%d" % int(current_inn["stock"][c]), fs, Color.WHITE))

	var fort := _label("Tower %d    Wall %d" % [int(current_inn["tower"]), int(current_inn["wall"])], fs, NAME_COLOR)
	fort.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(fort)
	var rules := _label("Both sides start the same.\nWin: Tower %d, destroy the enemy Tower, or any stockpile %d." % [int(cfg["win_tower"]), int(cfg["win_resource"])], _px(24, 30), Color("#D8C8FF"))
	rules.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rules.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(rules)

	var close_btn := _make_action_button("CLOSE", Color("#B14DFF"), 300)
	close_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close_btn.pressed.connect(_close_inn_panel)
	v.add_child(close_btn)


# ------------------------------------------------------------------ big card preview

func _close_preview() -> void:
	if preview != null and is_instance_valid(preview):
		preview.queue_free()
	preview = null


## Click anywhere outside the big card: close it and deselect.
func _dismiss_preview() -> void:
	_close_preview()
	selected = -1
	if state != null:
		_refresh()


func _open_preview() -> void:
	_close_preview()
	if selected < 0 or state.players[0]["hand"].size() <= selected:
		return
	var id: String = str(state.players[0]["hand"][selected])
	var affordable: bool = state.can_afford(0, selected)

	preview = Control.new()
	ui_root.add_child(preview)
	preview.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.0, 0.1, 0.82)
	preview.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed:
			_dismiss_preview())

	var center := CenterContainer.new()
	preview.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 20)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(v)

	var big := _make_card(id, false, true, 2.0 if portrait else 1.55)
	if not affordable:
		big.modulate = Color(0.62, 0.62, 0.62, 1.0)
	big.pressed.connect(_play_selected)
	v.add_child(big)

	var hint_text: String = "Tap the card again to play it" if affordable else "Not enough resources to play this"
	var hint := _label(hint_text, _px(30, 44), NAME_COLOR if affordable else Color("#FF7A8A"))
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(hint)

	var discard := _make_action_button("DISCARD", Color("#FF9F1C"), 360 if portrait else 260)
	discard.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	discard.pressed.connect(_discard_selected)
	v.add_child(discard)
