extends SceneTree
## Builds every screen in both orientations and walks a run through its phases.
## Run: godot --headless --path godot --script tests/ui_flow_test.gd

var failures: int = 0


func check(cond: bool, msg: String) -> void:
	if not cond:
		failures += 1
		print("FAIL: " + msg)


func _init() -> void:
	var scene: PackedScene = load("res://scenes/main.tscn")
	var m = scene.instantiate()
	root.add_child(m)
	await process_frame
	check(m.screen == "menu", "starts on the menu")
	for portrait in [false, true]:
		m.portrait = portrait
		m._apply_orientation_settings()
		m._show_screen("menu")
		m._start_run()
		check(m.screen == "intro", "run starts at intro")
		m._begin_fight()
		check(m.screen == "game", "fight starts the game screen")
		# Open and close the preview and the inn panel.
		m._on_card_pressed(0)
		check(m.preview != null, "preview opens")
		m._dismiss_preview()
		check(m.preview == null and m.selected == -1, "preview dismissed")
		m._toggle_inn_panel()
		check(m.inn_panel != null, "inn panel opens")
		m._close_inn_panel()
		m._ask_leave_run()
		check(m.confirm_panel != null, "leave-run confirmation opens")
		m._close_confirm()
		check(m.confirm_panel == null, "leave-run confirmation closes")
		# Win flow x3, then victory.
		for game in 3:
			m.state.winner = 0
			m.state.win_reason = "test"
			m.run.games_won += 1
			m._show_screen("win")
			m._after_win()
			if game < 2:
				check(m.screen == "upgrade" and m.upgrade_offer.size() == 3, "upgrade screen with 3 offers")
				m._pick_upgrade(str(m.upgrade_offer[0]))
				check(m.screen == "intro", "next intro after upgrade")
				m._begin_fight()
			else:
				check(m.screen == "victory", "victory after 3 wins")
		check(m.run.upgrades.size() == 2, "two upgrades picked")
		m._show_screen("victory")
		m._to_menu()
		check(m.screen == "menu", "back to menu")
		# Loss
		m._start_run()
		m._begin_fight()
		m.state.winner = 1
		m.state.win_reason = "test"
		m._show_screen("lose")
		m._to_menu()
		check(m.screen == "menu", "lose -> menu")
	print("UI flow checks failed: %d" % failures)
	quit(1 if failures > 0 else 0)
