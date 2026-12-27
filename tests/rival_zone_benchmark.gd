extends SceneTree
## Computer campaigns for #832: how rival armies meet and how campaigns end. Prints one row per campaign:
## map, difficulty, seed, last day, outcome, winner, battles won over other kingdoms, captures, heroes alive.
const Game = preload("res://scripts/core/game_state.gd")
const AI = preload("res://scripts/core/computer_opponent.gd")
const DAY_CAP := 60

func _initialize() -> void:
	for scenario: String in [Game.EXTRA_SMALL, Game.SEEDED_SMALL, Game.STANDARD]:
		for difficulty: int in [Game.AiDifficulty.NORMAL, Game.AiDifficulty.HARD]:
			for seed_value in range(21, 25):
				var game := Game.new(1, seed_value)
				var seats := [{"color": "Blue", "civilization": "Human"}]
				for color: String in ["Orange", "Purple", "Green"].slice(0, 3 if scenario == Game.STANDARD else 1):
					seats.append({"color": color, "civilization": "Human", "ai_difficulty": difficulty})
				if not game.reset(1, scenario, seats):
					printerr("setup failed")
					quit(1)
					return
				game.ai_difficulties[1] = difficulty
				while game.day <= DAY_CAP and game.campaign_outcome == Game.CampaignOutcome.ONGOING:
					AI.play_turn(game)
				var captures := 0
				var lost := 0
				var heroes := 0
				for id: int in game.factions:
					var stats := game.campaign_stats(id)
					captures += int(stats.get("captured", 0))
					lost += int(stats.get("heroes_defeated", 0))
					heroes += game.active_hero_count(id)
				print("ROW ", [scenario, difficulty, seed_value, game.day, game.campaign_outcome, game.winner, lost, captures, heroes])
	quit()
