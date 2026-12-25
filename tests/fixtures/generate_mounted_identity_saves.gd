extends SceneTree
const Game = preload("res://scripts/core/game_state.gd")
const Save = preload("res://scripts/core/campaign_save.gd")
const Art = preload("res://scripts/ui/art_assets.gd")
const Board = preload("res://scripts/ui/terrain_board.gd")
func _initialize() -> void:
    var dir := OS.get_cmdline_user_args()[0]
    var colors := ["Blue", "Orange", "Green", "Purple", "Yellow", "Rose"]
    var index := 0
    for cls: String in ["Warlord", "Warden", "Ranger"]:
        for variant: String in ["male", "female"]:
            var game := Game.new(1, 42)
            var color: String = colors[index]
            index += 1
            if game.factions[2].get("color", "Orange") == color:
                game.factions[2].color = game.factions[1].get("color", "Blue")
            game.factions[1].color = color
            var hero: Dictionary = game.selected_army(1).heroes[0]
            hero.class = cls
            hero.name = "Alden" if variant == "male" else "Mara"
            hero.portrait_variant = variant
            var path := dir.path_join("mounted-%s-%s.save" % [cls.to_lower(), variant])
            if Save.write(game, false, path) != OK:
                quit(1)
                return
            var loaded: Dictionary = Save.read(path)
            if loaded.get("error") != OK or loaded.state.snapshot() != game.snapshot():
                printerr("Fixture failed to round-trip: ", path)
                quit(1)
                return
            if (cls == "Warlord" and variant == "female") or (cls == "Ranger" and variant == "male"):
                hero.erase("portrait_variant")
                path = dir.path_join("mounted-legacy-%s-%s.save" % [cls.to_lower(), variant])
                if Save.write(game, false, path) != OK:
                    quit(1)
                    return
                loaded = Save.read(path)
                if loaded.get("error") != OK or loaded.state.snapshot() != game.snapshot():
                    printerr("Legacy fixture failed to round-trip: ", path)
                    quit(1)
                    return
                var before: Dictionary = loaded.state.snapshot().duplicate(true)
                var board = Board.new()
                board.state = loaded.state
                var marker: Texture2D = board._hero_marker_art(loaded.state.factions[1], loaded.state.selected_army(1))
                var expected: Texture2D = Art.texture("hero_mounted_%s_human_%s" % [cls.to_lower(), variant])
                var valid: bool = marker != null and marker == expected and loaded.state.snapshot() == before
                board.free()
                if not valid:
                    printerr("Legacy marker mismatch or save mutation: ", path)
                    quit(1)
                    return
                print("PASS legacy save marker and unchanged snapshot: ", path)
    quit(0)
