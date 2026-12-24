extends RefCounted
## The inn champion. Tries every affordable card on a copy of the game, never plays a
## card that loses on the spot, takes an immediate win when there is one, and otherwise
## plays the card that leaves the best board. `randomness` is the chance of a random
## (but still safe) move instead, so early champions make mistakes.

var randomness: float = 0.0
## Evaluation weights (tuned by simulation against the random AI).
var w_tower: float = 1.0
var w_wall: float = 0.6
var w_gen: float = 4.0
var w_stock: float = 0.5
var w_progress: float = 0.0
## Replies tried per candidate move (0 = look only at my own move).
var reply_samples: int = 12
var reply_weight: float = 0.6


func _init(p_randomness: float = 0.0) -> void:
	randomness = p_randomness


func act(state) -> void:
	var pi: int = state.current
	var hand: Array = state.players[pi]["hand"]
	var options: Array = []
	var best_index: int = -1
	var best_score: float = -INF
	for i in hand.size():
		if not state.can_afford(pi, i):
			continue
		var sim = state.clone()
		sim.play_card(i)
		if sim.winner == pi:
			state.play_card(i)
			return
		if sim.winner != -1:
			continue
		options.append(i)
		var score: float = _evaluate(sim, pi)
		if sim.current == pi:
			score += 6.0  # a play-again card keeps the turn
		elif reply_samples > 0:
			score = (1.0 - reply_weight) * score + reply_weight * _worst_reply(sim, pi)
		if score > best_score:
			best_score = score
			best_index = i
	if options.is_empty():
		state.discard_card(_pick_discard(state, pi))
		return
	if state.rng.randf() < randomness:
		best_index = options[state.rng.randi_range(0, options.size() - 1)]
	state.play_card(best_index)


## Tries a few random enemy card types on a copy and returns the worst result for pi.
## It never looks at the real enemy hand.
func _worst_reply(sim, pi: int) -> float:
	var foe: int = 1 - pi
	var worst: float = INF
	var tried: int = 0
	var guard: int = 0
	while tried < reply_samples and guard < reply_samples * 4:
		guard += 1
		var id: String = sim.draw_card(foe)
		var reply = sim.clone()
		reply.players[foe]["hand"][0] = id
		if not reply.can_afford(foe, 0):
			continue
		tried += 1
		reply.play_card(0)
		if reply.winner == foe:
			return -1000.0
		if reply.winner == pi:
			continue
		worst = minf(worst, _evaluate(reply, pi))
	if worst == INF:
		return _evaluate(sim, pi)
	return worst


## Higher is better for player pi.
func _evaluate(sim, pi: int) -> float:
	var me: Dictionary = sim.players[pi]
	var op: Dictionary = sim.players[1 - pi]
	var score: float = w_tower * float(int(me["tower"]) - int(op["tower"]))
	score += w_wall * float(int(me["wall"]) - int(op["wall"]))
	var my_best: float = 0.0
	var op_best: float = 0.0
	for c in sim.COLORS:
		score += w_gen * float(int(me["gen"][c]) - int(op["gen"][c]))
		score += w_stock * float(int(me["stock"][c]) - int(op["stock"][c]))
		my_best = maxf(my_best, float(int(me["stock"][c])) / float(int(sim.win_stock[pi][c])))
		op_best = maxf(op_best, float(int(op["stock"][c])) / float(int(sim.win_stock[1 - pi][c])))
	var my_t: float = float(int(me["tower"])) / float(int(sim.win_tower[pi]))
	var op_t: float = float(int(op["tower"])) / float(int(sim.win_tower[1 - pi]))
	score += w_progress * (maxf(my_best, my_t) * maxf(my_best, my_t) - maxf(op_best, op_t) * maxf(op_best, op_t))
	return score


## Nothing playable: throw away the card that costs the most (least likely to be played soon).
func _pick_discard(state, pi: int) -> int:
	var hand: Array = state.players[pi]["hand"]
	var worst: int = 0
	var worst_cost: int = -1
	for i in hand.size():
		var cost: int = state.card_cost(pi, str(hand[i]))
		if cost > worst_cost:
			worst_cost = cost
			worst = i
	return worst
