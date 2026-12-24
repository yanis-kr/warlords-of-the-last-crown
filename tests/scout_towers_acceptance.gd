extends RefCounted

const Game = preload("res://scripts/core/game_state.gd")
const AI = preload("res://scripts/core/computer_opponent.gd")

static func run(check: Callable) -> void:
    for layout in [Game.EXTRA_SMALL, Game.SMALL, Game.SEEDED_SMALL, Game.STANDARD, Game.LARGE]:
        for seed_value in [42, 51829]:
            var world := Game.new(1, seed_value, layout)
            var valid := not world._towers.is_empty()
            for tile: Vector2i in world._towers:
                valid = valid and not world.locations.has(tile) and not world.footprint_cells.has(tile) \
                    and tile != world.burial_tile and world.terrain[tile] != Game.Movement.Terrain.ROAD \
                    and Game.Movement.is_ground_passable(world.terrain, tile) \
                    and Game.Movement.DIRECTIONS.any(func(d): return world.terrain.get(tile + d * world._towers[tile].length) == Game.Movement.Terrain.ROAD)
            check.call(valid, "%s %d has clear roadside watches" % [layout, seed_value])
    var g := Game.new()
    var t := Vector2i(3, 11)
    var a := g.selected_army(1)
    a.tile = t
    a.movement_spent = Vector2i(1, 2)
    g._arrival(t)
    g._update_scouting(1)
    var n: int = a.troops.spearmen
    check.call(g.transfer_at_tower(1,t,"spearmen",1,false) and not g.transfer_at_tower(1,t,"spearmen",0,false) and a.troops.spearmen == n - 1, "one spear posted")
    a.movement_spent = Vector2i(0, 1)
    check.call(g.transfer_at_tower(1,t,"spearmen",1,true) and not g.transfer_at_tower(1,t,"spearmen",1,true) and a.troops.spearmen == n \
        and a.movement_spent == Vector2i(1, 2), "retrieval preserves fatigue and count")
    g.transfer_at_tower(1,t,"spearmen",1,false)
    a.tile = g.factions[1].capital.tile
    g.end_turn(1)
    check.call(g.tile_visibility(1, t + Vector2i(0,3)) == Game.Visibility.VISIBLE \
        and g.tile_visibility(1, t + Vector2i(0,4)) == Game.Visibility.EXPLORED, "survey fades to radius three")
    var b := g.selected_army(2)
    b.tile = Vector2i(6, 15)
    g._update_scouting(2)
    for y in [14,13,12,11,10,9,8,7]:
        if not g.move_direction(2, Vector2i.UP):
            break
    check.call(b.tile == Vector2i(6,7) and g._sightings.get(1, {}).size() == 1, "real road transit consolidated")
    var copy := Game.new()
    check.call(copy.restore_snapshot(g.snapshot()) and copy._towers == g._towers and copy._sightings == g._sightings,
        "staff and pending sightings survive save")
    b.tile = t + Vector2i.RIGHT
    b.movement_spent = Vector2i(0, 1)
    g._update_scouting(2)
    g.ai_difficulties[2] = Game.AiDifficulty.HARD
    check.call(not g.move_direction(2, Vector2i.LEFT) and AI._clear_watch(g,b) and b.tile == t \
        and g.tile_visibility(1,t) == Game.Visibility.EXPLORED, "Hard assaults sentry and ends sight")
    g.end_turn(2)
    var receipt := g.daily_report(1,false)
    check.call(receipt.get("sightings", []).size() == 1 and receipt.sightings[0].tile == Vector2i(6,8) \
        and receipt.sightings[0].direction == Vector2i.UP and g.daily_report(2,false).is_empty() \
        and copy.restore_snapshot(g.snapshot()), "last observed step persists privately after fall")
    var old := Game.new().snapshot()
    old.erase("towers")
    old.erase("sightings")
    check.call(copy.restore_snapshot(old) and copy._towers.is_empty(), "old map stays unchanged")
    var fresh := Game.new()
    var army := fresh.selected_army(1)
    army.tile = t
    fresh._arrival(t)
    fresh._update_scouting(1)
    var roster := fresh.army_origins(army)
    check.call(fresh.transfer_at_tower(1,t,"spearmen",4,false) and fresh.transfer_at_tower(1,t,"archers",3,false)
        and fresh.tower_garrison(1,t).used == 10 and not fresh.transfer_at_tower(2,t,"archers",1,true)
        and fresh.tower_garrison(2,t).is_empty(), "mixed stacks use real leadership and stay private")
    check.call(fresh.transfer_at_tower(1,t,"spearmen",4,true) and fresh.transfer_at_tower(1,t,"archers",3,true)
        and fresh.known_towers(1)[t].owner == 0 and fresh.army_origins(army) == roster, "withdrawal retains origins")
    army.troops = {"dragons": 1, "spearmen": 1}
    check.call(fresh.transfer_at_tower(1,t,"dragons",1,false) and fresh.tower_garrison(1,t).free == 0
        and not fresh.transfer_at_tower(1,t,"spearmen",1,false) and not Game.Movement.can_fly(army.troops),
        "one Dragon fills the tower")
    fresh.factions[1].armies.clear()
    fresh.factions[1].capital.owner = 2
    fresh._evaluate_victory()
    check.call(fresh._towers[t].owner == 0 and fresh._towers[t].garrison.is_empty(), "fallen kingdom loses its watch")
