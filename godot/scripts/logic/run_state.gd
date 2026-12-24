extends RefCounted
## One roguelike run: beat GAMES_TO_WIN inn champions in a row. After each win the
## player picks an upgrade that lasts for the rest of the run. Losing ends the run.
## Pure logic, no UI.

const GAMES_TO_WIN := 3
const OFFER_COUNT := 3

## id -> {name, desc}. Colour names match the UI (red = Stone, blue = Mana, green = Troops).
const UPGRADES := {
	"cost_red": {"name": "Quarry Contract", "color": "red",
		"desc": "Stone cards cost half.\nMana and Troops cards cost 1.5 more."},
	"cost_blue": {"name": "Arcane Tithe", "color": "blue",
		"desc": "Mana cards cost half.\nStone and Troops cards cost 1.5 more."},
	"cost_green": {"name": "Warband Pact", "color": "green",
		"desc": "Troops cards cost half.\nStone and Mana cards cost 1.5 more."},
	"fortify": {"name": "Bastion Doctrine", "color": "",
		"desc": "Start each game with double Wall\nbut half Tower."},
	"lean": {"name": "Lean Times", "color": "",
		"desc": "Start with -1 to every generator.\nYou need half as much stock to win."},
	"pact": {"name": "Strange Pact", "color": "",
		"desc": "Adds two free cards to your deck:\nDawn Boon (+1 all generators)\nDusk Curse (-5 all stock, plays itself)"},
}

var games_won: int = 0
var upgrades: Array = []
var used_inns: Array = []


## Number of the game being played or about to be played (1-based).
func game_number() -> int:
	return games_won + 1


func is_complete() -> bool:
	return games_won >= GAMES_TO_WIN


## Three different upgrades to choose from.
func offer(rng: RandomNumberGenerator) -> Array:
	var pool: Array = UPGRADES.keys()
	var picks: Array = []
	while picks.size() < OFFER_COUNT and not pool.is_empty():
		var i: int = rng.randi_range(0, pool.size() - 1)
		picks.append(pool[i])
		pool.remove_at(i)
	return picks


func add_upgrade(id: String) -> void:
	upgrades.append(id)


## Settings passed to GameState.mods.
func mods() -> Dictionary:
	var m := {"wall_mult": 1.0, "tower_mult": 1.0, "gen_delta": 0, "halvings": 0,
		"cost_mods": [], "extra_cards": []}
	for id in upgrades:
		match str(id):
			"cost_red", "cost_blue", "cost_green":
				m["cost_mods"].append({"color": str(UPGRADES[id]["color"])})
			"fortify":
				m["wall_mult"] = float(m["wall_mult"]) * 2.0
				m["tower_mult"] = float(m["tower_mult"]) * 0.5
			"lean":
				m["gen_delta"] = int(m["gen_delta"]) - 1
				m["halvings"] = int(m["halvings"]) + 1
			"pact":
				m["extra_cards"].append("dawn_boon")
				m["extra_cards"].append("dusk_curse")
	return m


## Enemy mistakes: the chance that the champion plays a random move. It shrinks as the run goes on.
func enemy_randomness() -> float:
	return [0.35, 0.15, 0.0][mini(games_won, 2)]
