extends RefCounted
## Card definitions loaded from data/cards.json, plus text generation for card faces.

const DataLoader = preload("res://scripts/logic/data_loader.gd")

var cards: Dictionary = {}
## Cards that can be drawn by default (36 normal cards).
var ids: Array = []
## Run-reward cards (white/black). Only enter a player's deck through upgrades.
var special_ids: Array = []


func _init(path: String = "res://data/cards.json") -> void:
	var arr: Variant = DataLoader.load_json(path)
	if arr == null:
		return
	for c in arr:
		cards[c["id"]] = c
		if c.get("special", false):
			special_ids.append(c["id"])
		else:
			ids.append(c["id"])


func get_card(id: String) -> Dictionary:
	return cards[id]


## The text shown on a card face: what the card does, one effect per line.
func describe(id: String) -> String:
	var c: Dictionary = cards[id]
	if c.has("text"):
		return str(c["text"])
	var lines: PackedStringArray = []
	for e in c["effects"]:
		lines.append(_describe_effect(e))
	if c.get("play_again", false):
		lines.append("Play again")
	return "\n".join(lines)


static func stat_label(stat: String) -> String:
	if stat.begins_with("gen_"):
		return stat.substr(4).capitalize() + " gen"
	return stat.capitalize()


static func operand_label(v: Variant) -> String:
	if typeof(v) == TYPE_STRING:
		var parts: PackedStringArray = str(v).split(".")
		var who: String = "your" if parts[0] == "self" else "enemy"
		return "%s %s" % [who, stat_label(parts[1])]
	return str(int(v))


static func cond_label(c: Dictionary) -> String:
	var l: Variant = c["l"]
	var r: Variant = c["r"]
	var op: String = str(c["op"])
	if typeof(l) == TYPE_STRING and typeof(r) == TYPE_STRING:
		var lp: PackedStringArray = str(l).split(".")
		var rp: PackedStringArray = str(r).split(".")
		if lp[1] == rp[1] and lp[0] != rp[0]:
			var who_l: String = "your" if lp[0] == "self" else "enemy"
			var who_r: String = "enemy's" if rp[0] == "enemy" else "yours"
			return "If %s %s %s %s" % [who_l, stat_label(lp[1]), op, who_r]
	return "If %s %s %s" % [operand_label(l), op, operand_label(r)]


func _describe_effect(e: Dictionary) -> String:
	var text: String = _describe_core(e)
	if e.has("cond"):
		text = "%s: %s" % [cond_label(e["cond"]), text]
	return text


func _describe_core(e: Dictionary) -> String:
	var amount: int = int(e["amount"])
	var signed_num: String = ("+" if amount >= 0 else "-") + str(absi(amount))
	var who: String = ""
	match str(e["target"]):
		"enemy":
			who = "Enemy "
		"both":
			who = "Both players "
	match str(e["op"]):
		"gen":
			return "%s%s %s generator" % [who, signed_num, str(e["res"]).capitalize()]
		"stock":
			return "%s%s %s" % [who, signed_num, str(e["res"]).capitalize()]
		"wall":
			return "%s%s Wall" % [who, signed_num]
		"tower":
			return "%s%s Tower" % [who, signed_num]
		"damage":
			if e.has("scale"):
				return "Deal %d x %s damage" % [absi(amount), operand_label(e["scale"])]
			return "Deal %d damage" % absi(amount)
		"steal":
			return "Steal %d %s" % [absi(amount), str(e["res"]).capitalize()]
	return "?"
