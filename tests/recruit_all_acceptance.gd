extends SceneTree

const Game = preload("res://scripts/core/game_state.gd")

func _initialize() -> void:
    var game := Game.new()
    var city: Dictionary = game.factions[1].capital
    city.buildings = ["Barracks", "Archery Range", "Stables", "Aerie", "Siege Workshop"]
    for troop: String in Game.Production.RECRUIT_ALL_ORDER:
        city.production[troop] = {"reserve": 2, "days_remaining": 1}
    city.garrison = {}
    city.garrison_origins = {}
    city.garrison_capacity = 100
    game.factions[1].gold = 400
    var before := game.snapshot()
    var proposal := game.preview_recruit_all(1, city.tile, 0)
    assert(proposal.available and proposal.quantities.heavy_shooters == 1)
    assert(proposal.quantities.archers == 1 and proposal.total_cost == 400)
    assert(game.snapshot() == before)
    var stale := proposal.duplicate(true)
    game.factions[1].gold = 401
    var stale_before := game.snapshot()
    assert(not game.recruit_all(1, city.tile, 0, stale).success)
    assert(game.snapshot() == stale_before)
    game.factions[1].gold = 400
    var result := game.recruit_all(1, city.tile, 0, proposal)
    assert(result.success and city.garrison.heavy_shooters == 1 and city.garrison.archers == 1)
    assert(city.garrison_origins.heavy_shooters[city.civilization] == 1)
    assert(game.factions[1].gold == 0)
    assert(not game.preview_recruit_all(1, city.tile, 999).available)
    print("Recruit All acceptance passed")
    quit()
