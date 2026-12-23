extends RefCounted
## Plays one random affordable card; discards a random card if nothing is affordable.
## Acts for whichever player is current, so it also works for AI-vs-AI simulation.


func act(state) -> void:
	var pi: int = state.current
	var hand: Array = state.players[pi]["hand"]
	var options: Array = []
	for i in hand.size():
		if state.can_afford(pi, i):
			options.append(i)
	if options.is_empty():
		state.discard_card(state.rng.randi_range(0, hand.size() - 1))
	else:
		state.play_card(options[state.rng.randi_range(0, options.size() - 1)])
