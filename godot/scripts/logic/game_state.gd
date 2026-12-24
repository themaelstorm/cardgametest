extends RefCounted
## Pure game logic: no nodes, no UI. Player 0 is the human, player 1 is the enemy.
## All rule values come from data/config.json, all cards from data/cards.json.
##
## Effect fields (see cards.json):
##   op      gen | stock | wall | tower | damage | steal
##   target  self | enemy | both
##   res     red | blue | green (gen, stock, steal)
##   amount  the value (a multiplier when "scale" is present)
##   scale   optional stat, e.g. "self.gen_green": amount * that stat
##   cond    optional {"l", "op", "r"}: effect only applies if true.
##           Operands are "self.<stat>", "enemy.<stat>" or a number.
##           Stats: tower, wall, red, blue, green, gen_red, gen_blue, gen_green.
##           All conditions of a card are checked BEFORE any of its effects apply.

const COLORS: Array = ["red", "blue", "green"]
const PLAYER_NAMES: Array = ["You", "Enemy"]
const TURN_NAMES: Array = ["Your", "Enemy"]

var db
var cfg: Dictionary
var rng := RandomNumberGenerator.new()
var players: Array = []
var current: int = 0
var winner: int = -1
var win_reason: String = ""
var event_log: Array = []
## Every card played or discarded: {"who": int, "id": String, "discarded": bool}
var play_history: Array = []
var turn_count: int = 0
## Optional Inn (see data/inns.json). When set before setup(), its values replace the
## starting tower, wall, generators and stockpiles from config.json for both players.
var inn: Dictionary = {}


## p_seed = 0 means a random seed. Any other value makes the game replayable.
func _init(p_db, p_cfg: Dictionary, p_seed: int = 0) -> void:
	db = p_db
	cfg = p_cfg
	if p_seed != 0:
		rng.seed = p_seed
	else:
		rng.randomize()


func setup() -> void:
	players = [_new_player(), _new_player()]
	for pi in 2:
		fill_hand(pi)
	current = 0
	winner = -1
	win_reason = ""
	event_log.clear()
	play_history.clear()
	turn_count = 0
	start_turn()


func _new_player() -> Dictionary:
	var gen := {}
	var stock := {}
	for c in COLORS:
		if inn.is_empty():
			gen[c] = int(cfg["starting_gen"])
			stock[c] = int(cfg["starting_stock"])
		else:
			gen[c] = int(inn["gen"][c])
			stock[c] = int(inn["stock"][c])
	return {
		"tower": int(inn["tower"]) if not inn.is_empty() else int(cfg["starting_tower"]),
		"wall": int(inn["wall"]) if not inn.is_empty() else int(cfg["starting_wall"]),
		"gen": gen,
		"stock": stock,
		"hand": [],
	}


func draw_card() -> String:
	return str(db.ids[rng.randi_range(0, db.ids.size() - 1)])


func fill_hand(pi: int) -> void:
	var hand: Array = players[pi]["hand"]
	while hand.size() < int(cfg["hand_size"]):
		hand.append(draw_card())


## Start of turn: the current player gains each resource equal to its generator.
func start_turn() -> void:
	turn_count += 1
	var p: Dictionary = players[current]
	for c in COLORS:
		p["stock"][c] = int(p["stock"][c]) + int(p["gen"][c])
	_log("--- %s turn ---" % TURN_NAMES[current])
	check_victory()


## Independent copy for "what if" checks (the AI uses it). Log and history start empty.
func clone():
	var s = get_script().new(db, cfg, 1)
	s.inn = inn
	s.players = players.duplicate(true)
	s.current = current
	s.winner = winner
	s.win_reason = win_reason
	s.turn_count = turn_count
	return s


## True if playing this card would hand the opponent an immediate win
## (for example a card that destroys your own tower).
func play_loses_for_actor(hand_index: int) -> bool:
	var actor: int = current
	var sim = clone()
	sim.play_card(hand_index)
	return sim.winner == 1 - actor


func can_afford(pi: int, hand_index: int) -> bool:
	var hand: Array = players[pi]["hand"]
	if hand_index < 0 or hand_index >= hand.size():
		return false
	var card: Dictionary = db.get_card(hand[hand_index])
	return int(players[pi]["stock"][card["color"]]) >= int(card["cost"])


## Plays a card for the current player. Returns false if the move is illegal.
## Ends the turn automatically unless the card is a play-again card.
func play_card(hand_index: int) -> bool:
	if winner != -1:
		return false
	if not can_afford(current, hand_index):
		return false
	var actor: int = current
	var p: Dictionary = players[actor]
	var hand: Array = p["hand"]
	var card_id: String = hand[hand_index]
	var card: Dictionary = db.get_card(card_id)
	var color: String = card["color"]
	p["stock"][color] = int(p["stock"][color]) - int(card["cost"])
	hand.remove_at(hand_index)
	play_history.append({"who": actor, "id": card_id, "discarded": false})
	_log("%s played: %s" % [PLAYER_NAMES[actor], card["name"]])

	var effects: Array = card["effects"]
	var active: Array = []
	for e in effects:
		active.append(_cond_ok(actor, e))
	for i in effects.size():
		if not active[i]:
			continue
		apply_effect(actor, effects[i])
		check_victory()
		if winner != -1:
			return true

	if card.get("play_again", false) and not hand.is_empty():
		_log("%s plays again." % PLAYER_NAMES[actor])
	else:
		end_turn()
	return true


## Discarding always ends the turn.
func discard_card(hand_index: int) -> bool:
	if winner != -1:
		return false
	var hand: Array = players[current]["hand"]
	if hand_index < 0 or hand_index >= hand.size():
		return false
	var card_id: String = hand[hand_index]
	var card: Dictionary = db.get_card(card_id)
	hand.remove_at(hand_index)
	play_history.append({"who": current, "id": card_id, "discarded": true})
	_log("%s discarded: %s" % [PLAYER_NAMES[current], card["name"]])
	end_turn()
	return true


## Draw back up to hand size, then pass the turn.
func end_turn() -> void:
	fill_hand(current)
	current = 1 - current
	start_turn()


# ---------------------------------------------------------------- stats and conditions

func get_stat(pi: int, stat: String) -> int:
	var p: Dictionary = players[pi]
	if stat == "tower":
		return int(p["tower"])
	if stat == "wall":
		return int(p["wall"])
	if stat.begins_with("gen_"):
		return int(p["gen"][stat.substr(4)])
	return int(p["stock"][stat])


## An operand is "self.<stat>", "enemy.<stat>" or a plain number.
func operand_value(actor: int, v: Variant) -> int:
	if typeof(v) == TYPE_STRING:
		var parts: PackedStringArray = str(v).split(".")
		var who: int = actor if parts[0] == "self" else 1 - actor
		return get_stat(who, parts[1])
	return int(v)


func _cond_ok(actor: int, e: Dictionary) -> bool:
	if not e.has("cond"):
		return true
	var c: Dictionary = e["cond"]
	var l: int = operand_value(actor, c["l"])
	var r: int = operand_value(actor, c["r"])
	match str(c["op"]):
		"<":
			return l < r
		"<=":
			return l <= r
		">":
			return l > r
		">=":
			return l >= r
		"==":
			return l == r
		"!=":
			return l != r
	return false


func resolve_amount(actor: int, e: Dictionary) -> int:
	var amount: int = int(e["amount"])
	if e.has("scale"):
		amount *= operand_value(actor, e["scale"])
	return amount


# ---------------------------------------------------------------- effects

## Applies one effect. Conditions are NOT checked here (play_card does that
## up front), so tests can call this directly.
func apply_effect(source: int, e: Dictionary) -> void:
	var amount: int = resolve_amount(source, e)
	var targets: Array = []
	match str(e["target"]):
		"self":
			targets = [source]
		"enemy":
			targets = [1 - source]
		"both":
			targets = [0, 1]
	for target in targets:
		_apply_to(source, int(target), e, amount)


func _apply_to(source: int, target: int, e: Dictionary, amount: int) -> void:
	var p: Dictionary = players[target]
	match str(e["op"]):
		"gen":
			var gen_res: String = e["res"]
			p["gen"][gen_res] = maxi(0, int(p["gen"][gen_res]) + amount)
		"stock":
			var stock_res: String = e["res"]
			p["stock"][stock_res] = maxi(0, int(p["stock"][stock_res]) + amount)
		"wall":
			p["wall"] = maxi(0, int(p["wall"]) + amount)
		"tower":
			p["tower"] = maxi(0, int(p["tower"]) + amount)
		"damage":
			var absorbed: int = mini(int(p["wall"]), amount)
			p["wall"] = int(p["wall"]) - absorbed
			p["tower"] = maxi(0, int(p["tower"]) - (amount - absorbed))
		"steal":
			# Moves up to `amount` of a stockpile from the target to the source.
			var steal_res: String = e["res"]
			var taken: int = mini(int(p["stock"][steal_res]), amount)
			p["stock"][steal_res] = int(p["stock"][steal_res]) - taken
			players[source]["stock"][steal_res] = int(players[source]["stock"][steal_res]) + taken


## Checked after every effect. The acting player is checked first.
func check_victory() -> void:
	if winner != -1:
		return
	var order: Array = [current, 1 - current]
	for pi in order:
		var p: Dictionary = players[pi]
		if int(p["tower"]) >= int(cfg["win_tower"]):
			_set_winner(pi, "Tower built to %d" % int(cfg["win_tower"]))
			return
		for c in COLORS:
			if int(p["stock"][c]) >= int(cfg["win_resource"]):
				_set_winner(pi, "%s stockpile reached %d" % [c.capitalize(), int(cfg["win_resource"])])
				return
	for pi in order:
		if int(players[pi]["tower"]) <= 0:
			_set_winner(1 - pi, "Enemy tower destroyed" if pi == 1 else "Your tower was destroyed")
			return


func _set_winner(pi: int, reason: String) -> void:
	winner = pi
	win_reason = reason
	_log("*** %s wins: %s ***" % [PLAYER_NAMES[pi], reason])


func _log(msg: String) -> void:
	event_log.append(msg)
