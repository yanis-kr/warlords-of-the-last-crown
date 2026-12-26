extends SceneTree
## Headless Hard mirrors. Each row reports map, seed, day, captures, recaptures and surviving field hero XP.
const Game = preload("res://scripts/core/game_state.gd")
const AI = preload("res://scripts/core/computer_opponent.gd")

func _initialize() -> void:
    for scenario in [Game.EXTRA_SMALL, Game.SEEDED_SMALL]:
        for seed_value in range(11, 17):
            var game := Game.new(1, seed_value)
            var seats := [{"color": "Blue", "civilization": "Human"},
                {"color": "Orange", "civilization": "Human", "ai_difficulty": Game.AiDifficulty.HARD}]
            if not game.reset(1, scenario, seats):
                quit(1)
                return
            game.ai_difficulties[1] = Game.AiDifficulty.HARD
            var repeat := 0
            var captures := 0
            while game.day <= 40 and game.campaign_outcome == Game.CampaignOutcome.ONGOING:
                var seat := game.player
                var previous: Dictionary = game.factions[seat].captured_settlements.duplicate()
                var owned := game.owned_settlements(seat).map(func(city): return city.tile)
                AI.play_turn(game)
                for city in game.settlements():
                    if city.owner == seat and not city.tile in owned:
                        captures += 1
                        repeat += int(previous.has(city.tile))
            var xp := 0
            for faction in game.factions.values():
                for army in faction.armies.values():
                    for hero in army.heroes:
                        xp += hero.experience
            print([scenario, seed_value, game.day, captures, repeat, xp])
    quit()
