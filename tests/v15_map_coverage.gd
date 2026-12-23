extends SceneTree

const Game = preload("res://scripts/core/game_state.gd")
const Move = Game.Movement

# Terrain-only travel from each opportunity. Exclude fog, combat delays and moving armies.
func _initialize() -> void:
    for scenario in [Game.EXTRA_SMALL, Game.SMALL, Game.SEEDED_SMALL, Game.STANDARD, Game.LARGE]:
        for world_seed in [8901, 9201]:
            var game := Game.new(1, world_seed, scenario)
            var access := game._wall_access.duplicate(true)
            var sites := game.locations.keys()
            for settlement: Dictionary in game.settlements():
                sites.append(settlement.tile)
                access[settlement.tile] = Move.TileAccess.GATE
            var covered := {}
            var options := []
            var budget := Move.allowance({"spearmen": 1})
            for tile: Vector2i in sites:
                var nearby := Move.reachable(game.terrain, tile, budget, access)
                covered.merge(nearby)
                covered[tile] = 0
                if game.footprint_cells.has(tile) and not game.hamlets.has(tile):
                    options.append(sites.filter(func(site: Vector2i) -> bool: return nearby.has(site)).size())
            var ground := 0
            var reached := 0
            for tile: Vector2i in game.terrain:
                if not game.is_wall(tile) and Move.is_ground_passable(game.terrain, tile):
                    ground += 1
                    reached += int(covered.has(tile))
            print(JSON.stringify({"map": scenario, "seed": world_seed, "sites": sites.size(),
                "ground": ground, "covered": reached, "opening_options": options}))
            if scenario in [Game.EXTRA_SMALL, Game.SMALL]:
                break
    quit()
