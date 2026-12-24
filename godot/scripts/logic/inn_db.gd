extends RefCounted
## Inn definitions from data/inns.json. An Inn sets both players' starting tower, wall,
## generators and stockpiles for one game.

const DataLoader = preload("res://scripts/logic/data_loader.gd")

var inns: Array = []


func _init(path: String = "res://data/inns.json") -> void:
	var arr: Variant = DataLoader.load_json(path)
	if arr != null:
		inns = arr


## Random inn, never the one with exclude_id (so consecutive games differ).
func pick_random(rng: RandomNumberGenerator, exclude_id: String = "") -> Dictionary:
	var pool: Array = []
	for inn in inns:
		if str(inn["id"]) != exclude_id:
			pool.append(inn)
	if pool.is_empty():
		pool = inns
	return pool[rng.randi_range(0, pool.size() - 1)]


## Random inn that is not in used_ids (a run never repeats an inn). Falls back to any inn.
func pick_unused(rng: RandomNumberGenerator, used_ids: Array) -> Dictionary:
	var pool: Array = []
	for inn in inns:
		if not used_ids.has(str(inn["id"])):
			pool.append(inn)
	if pool.is_empty():
		pool = inns
	return pool[rng.randi_range(0, pool.size() - 1)]
