extends RefCounted

const Game = preload("res://scripts/core/game_state.gd")
const AI = preload("res://scripts/core/computer_opponent.gd")

static func run(check: Callable) -> void:
    _approach_projection(check)
    _edge_cases(check)
    for layout in [Game.EXTRA_SMALL, Game.SMALL, Game.SEEDED_SMALL, Game.STANDARD, Game.LARGE]:
        for seed_value in [42, 51829]:
            var world := Game.new(1, seed_value, layout)
            var valid := not world._towers.is_empty()
            for tile: Vector2i in world._towers:
                valid = valid and not world.locations.has(tile) and not world.footprint_cells.has(tile) \
                    and tile != world.burial_tile and world.terrain[tile] != Game.Movement.Terrain.ROAD \
                    and Game.Movement.is_ground_passable(world.terrain, tile) \
                    and Game.Movement.DIRECTIONS.any(func(d): return world.terrain.get(tile + d * world._towers[tile].length) == Game.Movement.Terrain.ROAD)
                var site: Dictionary = world._towers[tile]
                var open := []
                for side: Vector2i in Game.Movement.DIRECTIONS:
                    if Game.Movement.step_cost(world.terrain, tile, tile + side, false, 0, world._wall_access) > 0:
                        open.append(side)
                valid = valid and open == [site.approach]
                var road: Vector2i = tile + site.approach * site.length
                valid = valid and world.terrain[road] == Game.Movement.Terrain.ROAD
                for n in range(1, site.length + 1):
                    var entry: Vector2i = tile + site.approach * n
                    valid = valid and Game.Movement.step_cost(world.terrain, entry, entry - site.approach, false, 0, world._wall_access) > 0
            check.call(valid, "%s %d has clear roadside watches" % [layout, seed_value])
            # A hostile tower may not be entered without combat. Blocking every
            # tower at once must leave all other previously reachable ground
            # reachable, including roads and objectives, from every capital.
            var access: Dictionary = world._wall_access.duplicate()
            for tile: Vector2i in world._towers:
                access[tile] = Game.Movement.TileAccess.BLOCKED
            var bypass := true
            for faction: Dictionary in world.factions.values():
                var start: Vector2i = faction.capital.tile
                var ordinary := Game.Movement.reachable(world.terrain, start, 1200, world._wall_access)
                var blocked := Game.Movement.reachable(world.terrain, start, 1200, access)
                for tile: Vector2i in ordinary:
                    if not world._towers.has(tile) and not blocked.has(tile):
                        bypass = false
                        break
            check.call(bypass, "%s %d towers preserve reachable ground when all are blocked" % [layout, seed_value])
    var g := Game.new()
    var t := Vector2i(3, 11)
    g._clear_watch(t)  # the neutral guard has its own tests (watchtower_guards_acceptance.gd)
    var a := g.selected_army(1)
    a.tile = t
    a.movement_spent = Vector2i(1, 2)
    g._arrival(t)
    g._update_scouting(1)
    var n: int = a.troops.spearmen
    check.call(g.transfer_at_tower(1, t, "spearmen", 1, false) and not g.transfer_at_tower(1, t, "spearmen", 0, false) and a.troops.spearmen == n - 1, "one spear posted")
    a.movement_spent = Vector2i(0, 1)
    check.call(g.transfer_at_tower(1, t, "spearmen", 1, true) and not g.transfer_at_tower(1, t, "spearmen", 1, true) and a.troops.spearmen == n \
        and Game.Movement.stack_spent(a, "spearmen") == Vector2i(1, 2), "retrieval preserves fatigue and count")
    g.transfer_at_tower(1, t, "spearmen", 1, false)
    a.tile = g.factions[1].capital.tile
    g.end_turn(1)
    g._update_scouting(1)  # the tile was set directly; a real move refreshes sight
    check.call(g.tile_visibility(1, t + Vector2i(0, 3)) == Game.Visibility.VISIBLE \
        and g.tile_visibility(1, t + Vector2i(0, 4)) == Game.Visibility.EXPLORED, "survey fades to radius three")
    var b := g.selected_army(2)
    b.tile = Vector2i(6, 15)
    g._update_scouting(2)
    for y in [14, 13, 12, 11, 10, 9, 8, 7]:
        if not g.move_direction(2, Vector2i.UP):
            break
    check.call(b.tile == Vector2i(6, 7) and g._sightings.get(1, {}).size() == 1, "real road transit consolidated")
    var copy := Game.new()
    check.call(copy.restore_snapshot(g.snapshot()) and copy._towers == g._towers and copy._sightings == g._sightings,
        "staff and pending sightings survive save")
    b.tile = t + Vector2i.RIGHT
    b.movement_spent = Vector2i(0, 1)
    g._update_scouting(2)
    g.ai_difficulties[2] = Game.AiDifficulty.HARD
    check.call(g.inspect_destination(2, t).status == "encounter" and g._observed_defense(2, t).walls == Game.Watch.DEFENSE
        and not g.battle_forecast(2, t).is_empty(), "assault preview sees the same defense and requires consent")
    check.call(not g.move_direction(2, Vector2i.LEFT) and AI._clear_watch(g, b) and b.tile == t \
        and g.tile_visibility(1, t) == Game.Visibility.EXPLORED, "Hard assaults sentry and ends sight")
    g.end_turn(2)
    var receipt := g.daily_report(1, false)
    check.call(receipt.get("sightings", []).size() == 1 and receipt.sightings[0].tile == Vector2i(6, 8) \
        and receipt.sightings[0].direction == Vector2i.UP and g.daily_report(2, false).is_empty() \
        and copy.restore_snapshot(g.snapshot()), "last observed step persists privately after fall")
    var old := Game.new().snapshot()
    old.erase("towers")
    old.erase("sightings")
    check.call(copy.restore_snapshot(old) and copy._towers.is_empty(), "old map stays unchanged")
    var fresh := Game.new()
    fresh._clear_watch(t)
    var army := fresh.selected_army(1)
    army.tile = t
    fresh._arrival(t)
    fresh._update_scouting(1)
    var roster := fresh.army_origins(army)
    check.call(fresh.transfer_at_tower(1, t, "spearmen", 4, false) and fresh.transfer_at_tower(1, t, "archers", 3, false)
        and fresh.tower_garrison(1, t).used == 10 and not fresh.transfer_at_tower(2, t, "archers", 1, true)
        and fresh.tower_garrison(2, t).is_empty(), "mixed stacks use real leadership and stay private")
    check.call(fresh.transfer_at_tower(1, t, "spearmen", 4, true) and fresh.transfer_at_tower(1, t, "archers", 3, true)
        and fresh.known_towers(1)[t].owner == 0 and fresh.army_origins(army) == roster, "withdrawal retains origins")
    army.troops = {"dragons": 1, "spearmen": 1}
    check.call(fresh.transfer_at_tower(1, t, "dragons", 1, false) and fresh.tower_garrison(1, t).free == 0
        and not fresh.transfer_at_tower(1, t, "spearmen", 1, false) and not Game.Movement.can_fly(army.troops),
        "one Dragon fills the tower")
    army.heroes[0].leadership = 70
    check.call(copy.restore_snapshot(fresh.snapshot()) and copy.tower_garrison(1, t).free == 0
        and not copy.transfer_at_tower(1, t, "dragons", 1, true), "a posted Dragon survives reload and needs more than 69 free leadership")
    copy.selected_army(1).heroes[0].leadership = 71
    check.call(copy.transfer_at_tower(1, t, "dragons", 1, true), "70 free leadership suffices to take the Dragon back")
    fresh.factions[1].armies.clear()
    fresh.factions[1].capital.owner = 2
    fresh._evaluate_victory()
    check.call(fresh._towers[t].owner == 0 and fresh._towers[t].garrison.is_empty(), "fallen kingdom loses its watch")
    _combat(check)

static func _edge_cases(check: Callable) -> void:
    var g := Game.new(1, 42)
    var t := Vector2i(3, 11)
    g._clear_watch(t)  # the neutral guard has its own tests (watchtower_guards_acceptance.gd)
    var a := g.selected_army(1)
    a.tile = t
    a.troops = {}
    g._explored[1].clear()
    g._watch_arrival(a, t + Vector2i.RIGHT)
    var surveyed: Dictionary = g._explored[1].duplicate()
    check.call(g._towers[t].surveyed.has(1) and not surveyed.is_empty()
        and not g.transfer_at_tower(1, t, "spearmen", 1, false) and g._towers[t].owner == 0,
        "hero without eligible troops surveys without staffing")
    g._explored[1].clear()
    g._watch_arrival(a, t + Vector2i.RIGHT)
    check.call(g._explored[1].is_empty() and not surveyed.is_empty(), "re-entry does not repeat the survey")
    a.troops = {"spearmen": 1}
    check.call(g.transfer_at_tower(1, t, "spearmen", 1, false) and a.troops.is_empty()
        and g.transfer_at_tower(1, t, "spearmen", 1, true) and a.troops.get("spearmen", 0) == 1,
        "last troop can be posted and retrieved by its hero")
    g.transfer_at_tower(1, t, "spearmen", 1, false)
    a.tile = g.factions[1].capital.tile
    g.end_turn(1)
    var b := g.selected_army(2)
    b.tile = t + Vector2i.RIGHT
    g._update_scouting(2)
    var first := g.attack_tower(2, t)
    var posted := g.transfer_at_tower(2, t, "spearmen", 1, false)
    b.tile = g.factions[2].capital.tile
    g.end_turn(2)
    a.tile = t + Vector2i.RIGHT
    a.troops = {"dragons": 1}
    g._update_scouting(1)
    var second := g.attack_tower(1, t)
    check.call(not first.is_empty() and posted and not second.is_empty() and g._towers[t].owner == 0
        and g.transfer_at_tower(1, t, "dragons", 1, false) and g._towers[t].owner == 1,
        "conquest, hostile restaffing and recapture replace ownership")

static func _combat(check: Callable) -> void:
    var g := Game.new(1, 42)
    var t := Vector2i(3, 11)
    g._clear_watch(t)
    var a := g.selected_army(1)
    a.tile = t
    g._arrival(t)
    g._update_scouting(1)
    g.transfer_at_tower(1, t, "spearmen", 2, false)
    a.tile = g.factions[1].capital.tile
    g.end_turn(1)
    var b := g.selected_army(2)
    var hidden: Dictionary = g.known_towers(2)
    check.call(not hidden.has(t) and g.tower_garrison(2, t).is_empty() and not g.can_attack_tower(2, t),
        "unexplored watch exposes neither ownership nor roster")
    b.tile = t + Vector2i.RIGHT
    g._update_scouting(2)
    var before := g.snapshot()
    var xp: int = b.heroes[0].experience
    var gold: int = g.factions[2].gold
    var hit := g.attack_tower(2, t)
    var replay := Game.new()
    check.call(replay.restore_snapshot(before) and replay.attack_tower(2, t) == hit and not hit.is_empty()
        and hit.rounds[0].details.defender_defense.wall_defense == Game.Watch.DEFENSE,
        "tower assault replays the same rounds with flat defense")
    check.call(b.heroes[0].experience == xp and g.factions[2].gold == gold and g.attack_tower(2, t).is_empty()
        and g.transfer_at_tower(2, t, "archers", 2, false), "no farmable reward and occupier can restaff")
    var marker: Dictionary = g.known_towers(1)[t]
    check.call(marker.owner == -1 and not marker.staffed and marker.surveyed,
        "previous owner sees no hidden recapture strength")
    var corrupt := g.snapshot()
    corrupt.towers[t].garrison.archers = 999
    check.call(not replay.restore_snapshot(corrupt), "oversize watch rejected on restore")

static func _approach_projection(check: Callable) -> void:
    var game := Game.new(1, 42, Game.STANDARD)
    var tile: Vector2i = game._towers.keys().front()
    var tower: Dictionary = game._towers[tile]
    var near: Vector2i = tile + tower.approach
    game._visible[1].clear()
    game._explored[1].clear()
    check.call(not game.known_towers(1).has(tile), "an unexplored tower has no marker or road")
    game._explored[1][tile] = true
    check.call(game.known_towers(1)[tile].spur_tiles.is_empty(), "knowing a tower does not reveal its spur")
    game._explored[1][near] = true
    game._explored[1][near + tower.approach] = true
    var marker: Dictionary = game.known_towers(1)[tile]
    check.call(marker.variant == "mountain" and marker.spur_tiles == [near] and marker.bridge_tiles.is_empty(),
        "fully explored mountain spur excludes the tower and main road")
    # Generated mountain spurs currently have one intermediate tile. Exercise
    # the same projection with a longer approach and a hole in explored land.
    tower.length = 3
    var far: Vector2i = near + tower.approach
    game._explored[1].erase(near)
    check.call(game.known_towers(1)[tile].spur_tiles == [far], "partial exploration does not fill gaps")
    game._visible[1][near] = true
    check.call(game.known_towers(1)[tile].spur_tiles == [near, far], "visible and remembered tiles follow spur order")
    var island := Game.new()
    var quay := Vector2i(3, 11)
    island._explored[1][quay] = true
    island._explored[1][quay + Vector2i.RIGHT] = true
    var known: Dictionary = island.known_towers(1)[quay]
    check.call(known.spur_tiles.is_empty() and known.bridge_tiles == [quay + Vector2i.RIGHT],
        "island bridge stays separate and hides unexplored squares")
