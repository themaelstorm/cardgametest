extends SceneTree
## Headless check of the rules and card data, then 1000 random AI-vs-AI games.
## Run from the godot/ folder:
##   godot --headless --path . --script res://tests/smoke_test.gd

const DataLoader = preload("res://scripts/logic/data_loader.gd")
const InnDB = preload("res://scripts/logic/inn_db.gd")
const CardDB = preload("res://scripts/logic/card_db.gd")
const GameState = preload("res://scripts/logic/game_state.gd")
const RandomAI = preload("res://scripts/logic/random_ai.gd")
const CardIcon = preload("res://scripts/ui/card_icon.gd")

var failures: int = 0


func check(cond: bool, msg: String) -> void:
	if not cond:
		failures += 1
		print("FAIL: ", msg)


func new_game(db, cfg: Dictionary, seed_value: int):
	var s = GameState.new(db, cfg, seed_value)
	s.setup()
	return s


func _init() -> void:
	var cfg: Dictionary = DataLoader.load_json("res://data/config.json")
	var db = CardDB.new()
	check(db.ids.size() == 36, "36 cards loaded, got %d" % db.ids.size())

	# Card data: valid colors, every card has an icon drawing and readable text.
	var icon_checker = CardIcon.new()
	var per_color := {"red": 0, "blue": 0, "green": 0}
	for id in db.ids:
		var c: Dictionary = db.get_card(id)
		check(GameState.COLORS.has(c["color"]), "valid color: " + str(id))
		per_color[c["color"]] = int(per_color[c["color"]]) + 1
		check(int(c["cost"]) >= 0, "cost: " + str(id))
		check(icon_checker.has_method("_icon_" + str(c["icon"])), "icon drawing exists: " + str(id))
		var text: String = db.describe(id)
		check(text != "" and not text.contains("?"), "card text: " + str(id) + " -> " + text)
	icon_checker.free()
	for color_name in per_color:
		check(per_color[color_name] == 12, "12 %s cards, got %d" % [color_name, per_color[color_name]])

	# Damage hits the wall first, overflow goes to the tower.
	var s = new_game(db, cfg, 1)
	s.players[1]["wall"] = 3
	s.players[1]["tower"] = 20
	s.apply_effect(0, {"op": "damage", "target": "enemy", "amount": 5})
	check(s.players[1]["wall"] == 0 and s.players[1]["tower"] == 18, "damage overflow")

	# Direct tower damage ignores the wall.
	s.players[1]["wall"] = 10
	s.apply_effect(0, {"op": "tower", "target": "enemy", "amount": -5})
	check(s.players[1]["wall"] == 10 and s.players[1]["tower"] == 13, "direct tower damage")

	# Nothing goes below zero.
	s.players[1]["gen"]["red"] = 0
	s.players[1]["stock"]["red"] = 1
	s.apply_effect(0, {"op": "gen", "target": "enemy", "res": "red", "amount": -1})
	s.apply_effect(0, {"op": "stock", "target": "enemy", "res": "red", "amount": -2})
	check(s.players[1]["gen"]["red"] == 0 and s.players[1]["stock"]["red"] == 0, "floor at zero")

	# Steal moves up to the amount from the enemy stockpile to yours.
	var st = new_game(db, cfg, 11)
	st.players[0]["stock"]["red"] = 5
	st.players[1]["stock"]["red"] = 2
	st.apply_effect(0, {"op": "steal", "target": "enemy", "res": "red", "amount": 3})
	check(st.players[0]["stock"]["red"] == 7 and st.players[1]["stock"]["red"] == 0, "steal capped by victim stock")

	# Target "both" hits both players.
	var sb = new_game(db, cfg, 12)
	sb.apply_effect(0, {"op": "tower", "target": "both", "amount": -5})
	check(sb.players[0]["tower"] == 15 and sb.players[1]["tower"] == 15, "both players lose tower")

	# Start of turn: gain resources equal to generators; zero generator gains nothing.
	var s2 = new_game(db, cfg, 2)
	check(s2.players[0]["stock"]["red"] == 7, "start-of-turn gain (5 + 2)")
	s2.players[1]["gen"]["blue"] = 0
	var before: int = s2.players[1]["stock"]["blue"]
	s2.end_turn()
	check(s2.players[1]["stock"]["blue"] == before, "zero generator gains nothing")

	# Play-again keeps the turn; a normal card ends it.
	var s3 = new_game(db, cfg, 3)
	s3.players[0]["hand"][0] = "quick_mortar"
	s3.players[0]["stock"]["red"] = 10
	check(s3.play_card(0), "play quick_mortar")
	check(s3.current == 0, "play-again keeps turn")
	s3.players[0]["hand"][0] = "palisade"
	check(s3.play_card(0), "play palisade")
	check(s3.current == 1, "normal card ends turn")
	check(s3.players[0]["hand"].size() == 6, "hand refilled to 6")
	check(s3.play_history.size() == 2 and s3.play_history[1]["id"] == "palisade", "play history recorded")

	# Cannot play an unaffordable card.
	var s4 = new_game(db, cfg, 4)
	s4.players[0]["hand"][0] = "landslide"
	s4.players[0]["stock"]["red"] = 0
	check(not s4.play_card(0), "unaffordable card rejected")

	# Conditions are checked before any effect applies: behind -> +8 only.
	var c1 = new_game(db, cfg, 21)
	c1.players[0]["wall"] = 2
	c1.players[1]["wall"] = 10
	c1.players[0]["hand"][0] = "hold_the_line"
	c1.players[0]["stock"]["red"] = 10
	check(c1.play_card(0), "play hold_the_line (behind)")
	check(c1.players[0]["wall"] == 10, "hold_the_line behind gives +8 only, wall=%d" % c1.players[0]["wall"])

	# ... and ahead -> +3 only.
	var c2 = new_game(db, cfg, 22)
	c2.players[0]["wall"] = 12
	c2.players[1]["wall"] = 5
	c2.players[0]["hand"][0] = "hold_the_line"
	c2.players[0]["stock"]["red"] = 10
	check(c2.play_card(0), "play hold_the_line (ahead)")
	check(c2.players[0]["wall"] == 15, "hold_the_line ahead gives +3 only, wall=%d" % c2.players[0]["wall"])

	# Breakthrough: no enemy wall -> 12 to the tower; with a wall -> 4 damage.
	var b1 = new_game(db, cfg, 23)
	b1.players[1]["wall"] = 0
	b1.players[1]["tower"] = 20
	b1.players[0]["hand"][0] = "breakthrough"
	b1.players[0]["stock"]["green"] = 10
	check(b1.play_card(0), "play breakthrough (no wall)")
	check(b1.players[1]["tower"] == 8, "breakthrough vs no wall, tower=%d" % b1.players[1]["tower"])
	var b2 = new_game(db, cfg, 24)
	b2.players[1]["wall"] = 3
	b2.players[1]["tower"] = 20
	b2.players[0]["hand"][0] = "breakthrough"
	b2.players[0]["stock"]["green"] = 10
	check(b2.play_card(0), "play breakthrough (wall)")
	check(b2.players[1]["wall"] == 0 and b2.players[1]["tower"] == 19, "breakthrough vs wall")

	# Scaling: Horde Strike deals 3 x your green generator.
	var h1 = new_game(db, cfg, 25)
	h1.players[0]["gen"]["green"] = 4
	h1.players[1]["wall"] = 5
	h1.players[1]["tower"] = 20
	h1.players[0]["hand"][0] = "horde_strike"
	h1.players[0]["stock"]["green"] = 10
	check(h1.play_card(0), "play horde_strike")
	check(h1.players[1]["wall"] == 0 and h1.players[1]["tower"] == 13, "horde_strike deals 12")

	# Win conditions.
	var s5 = new_game(db, cfg, 5)
	s5.players[1]["wall"] = 0
	s5.players[1]["tower"] = 4
	s5.apply_effect(0, {"op": "damage", "target": "enemy", "amount": 5})
	s5.check_victory()
	check(s5.winner == 0, "tower destroyed ends game")

	var s6 = new_game(db, cfg, 6)
	s6.players[0]["tower"] = 50
	s6.check_victory()
	check(s6.winner == 0, "tower 50 wins")

	var s7 = new_game(db, cfg, 7)
	s7.players[0]["stock"]["green"] = 60
	s7.check_victory()
	check(s7.winner == 0, "resource 60 wins")

	# Card text.
	check(db.describe("mana_lance") == "Enemy -5 Tower", "text: " + db.describe("mana_lance"))
	check(db.describe("stonecutters") == "+1 Red generator", "text: " + db.describe("stonecutters"))
	check(db.describe("quick_mortar") == "+1 Wall\nPlay again", "text: " + db.describe("quick_mortar"))
	check(db.describe("eclipse") == "Both players -5 Tower", "text: " + db.describe("eclipse"))
	check(db.describe("tax_collector") == "Steal 3 Red", "text: " + db.describe("tax_collector"))
	check(db.describe("horde_strike") == "Deal 3 x your Green gen damage", "text: " + db.describe("horde_strike"))
	check(db.describe("hold_the_line") == "If your Wall < enemy's: +8 Wall\nIf your Wall >= enemy's: +3 Wall",
		"text: " + db.describe("hold_the_line"))
	check(db.describe("breakthrough") == "If enemy Wall == 0: Deal 12 damage\nIf enemy Wall > 0: Deal 4 damage",
		"text: " + db.describe("breakthrough"))

	# AI never plays a card that loses the game on the spot (Eclipse at tower 5).
	var sa = new_game(db, cfg, 41)
	sa.current = 1
	sa.players[1]["tower"] = 5
	sa.players[0]["tower"] = 30
	sa.players[1]["stock"]["blue"] = 20
	sa.players[1]["hand"] = ["eclipse", "eclipse", "eclipse", "eclipse", "eclipse", "eclipse"]
	check(sa.play_loses_for_actor(0), "eclipse at tower 5 loses for the actor")
	RandomAI.new().act(sa)
	check(sa.winner == -1, "AI must not kill itself with eclipse")
	check(sa.players[1]["tower"] == 5, "AI discarded instead of playing eclipse")

	# Inns: data valid, values reach both players, picks never repeat back to back.
	var inn_db = InnDB.new()
	check(inn_db.inns.size() == 3, "3 inns loaded, got %d" % inn_db.inns.size())
	var inn_rng := RandomNumberGenerator.new()
	inn_rng.seed = 99
	for inn in inn_db.inns:
		check(str(inn["name"]) != "" and str(inn["blurb"]) != "", "inn text: " + str(inn["id"]))
		var si = GameState.new(db, cfg, 31)
		si.inn = inn
		si.setup()
		for pi in 2:
			var pl: Dictionary = si.players[pi]
			check(int(pl["tower"]) == int(inn["tower"]) and int(pl["wall"]) == int(inn["wall"]), "inn tower/wall: " + str(inn["id"]))
			for c in GameState.COLORS:
				check(int(pl["gen"][c]) == int(inn["gen"][c]), "inn gen: " + str(inn["id"]))
				var expected: int = int(inn["stock"][c]) + (int(inn["gen"][c]) if pi == 0 else 0)
				check(int(pl["stock"][c]) == expected, "inn stock: " + str(inn["id"]))
		var sims: Array = [0, 0]
		var sim_ai = RandomAI.new()
		for k in 300:
			var sg = GameState.new(db, cfg, k + 5000)
			sg.inn = inn
			sg.setup()
			var g2: int = 0
			while sg.winner == -1 and g2 < 2000:
				sim_ai.act(sg)
				g2 += 1
			check(sg.winner != -1, "inn game finished: " + str(inn["id"]))
			if sg.winner != -1:
				sims[sg.winner] += 1
		print("Inn %s: P0 %d vs P1 %d (300 games)" % [inn["name"], sims[0], sims[1]])
	var last_id: String = ""
	for k in 60:
		var picked: Dictionary = inn_db.pick_random(inn_rng, last_id)
		check(str(picked["id"]) != last_id, "inn pick repeats")
		last_id = str(picked["id"])

	# Simulation.
	var games: int = 1000
	var wins: Array = [0, 0]
	var unfinished: int = 0
	var total_turns: int = 0
	var reasons := {}
	var ai = RandomAI.new()
	for seed_value in range(1, games + 1):
		var st2 = new_game(db, cfg, seed_value + 1000)
		var guard: int = 0
		while st2.winner == -1 and guard < 2000:
			ai.act(st2)
			guard += 1
		if st2.winner == -1:
			unfinished += 1
		else:
			wins[st2.winner] += 1
			total_turns += st2.turn_count
			var key: String = st2.win_reason.substr(0, 14)
			reasons[key] = int(reasons.get(key, 0)) + 1
	check(unfinished == 0, "%d games did not finish" % unfinished)
	print("Games: %d | P0 wins: %d | P1 wins: %d | unfinished: %d" % [games, wins[0], wins[1], unfinished])
	if games > unfinished:
		print("Average turns: %.1f" % (float(total_turns) / float(games - unfinished)))
	print("Win reasons: ", reasons)
	print("Rule checks failed: %d" % failures)
	quit(1 if failures > 0 else 0)
