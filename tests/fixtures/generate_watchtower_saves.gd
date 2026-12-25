extends SceneTree
const Game = preload("res://scripts/core/game_state.gd")
const Save = preload("res://scripts/core/campaign_save.gd")
func _initialize() -> void:
    var found := {}
    for size in [Game.EXTRA_SMALL, Game.SMALL, Game.STANDARD]:
        for seed_value in range(1, 60):
            var game := Game.new(1, seed_value, size)
            for tile: Vector2i in game._towers:
                var variant: String = game._towers[tile].variant
                if found.has(variant):
                    continue
                var army: Dictionary = game.selected_army(1)
                game._clear_watch(tile)
                army.tile = tile
                game._arrival(tile)
                game._update_scouting(1)
                if variant == "mountain":
                    game.transfer_at_tower(1, tile, "spearmen", 1, false)
                var path := "res://build/test-fixtures/tower-%s.save" % variant
                DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path).get_base_dir())
                if Save.write(game, false, ProjectSettings.globalize_path(path)) != OK:
                    quit(2)
                    return
                found[variant] = [size, seed_value, tile]
            if found.size() == 2:
                print(found)
                quit()
                return
    printerr("Could not find both watchtower variants")
    quit(1)
