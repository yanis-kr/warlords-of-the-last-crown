extends RefCounted

const Footprints = preload("res://scripts/core/footprints.gd")
const Terrain = preload("res://scripts/core/movement.gd").Terrain

static func create(size: Vector2i, rng: RandomNumberGenerator, home: Vector2i, sites: Array, hamlets: Array) -> Dictionary:
    var terrain := {}
    for y in range(size.y):
        for x in range(size.x):
            terrain[Vector2i(x, y)] = Terrain.GRASSLAND
    var biome_types := [Terrain.FOREST, Terrain.HILLS, Terrain.SWAMP, Terrain.WATER, Terrain.MOUNTAINS, Terrain.SNOW]
    for biome in biome_types:
        for _patch in range(3):
            var center := Vector2i(rng.randi_range(2, size.x - 3), rng.randi_range(2, size.y - 3))
            var radius := rng.randi_range(2, 4)
            for y in range(maxi(0, center.y - radius), mini(size.y, center.y + radius + 1)):
                for x in range(maxi(0, center.x - radius), mini(size.x, center.x + radius + 1)):
                    var tile := Vector2i(x, y)
                    if center.distance_squared_to(tile) <= radius * radius:
                        terrain[tile] = biome
    for site: Vector2i in sites:
        for x in range(mini(home.x, site.x), maxi(home.x, site.x) + 1):
            terrain[Vector2i(x, home.y)] = Terrain.ROAD
        for y in range(mini(home.y, site.y), maxi(home.y, site.y) + 1):
            terrain[Vector2i(site.x, y)] = Terrain.ROAD
    var cells := {}
    for gate: Vector2i in [home] + hamlets:
        var offsets := Footprints.castle(-1 if gate == home else 1, -1 if gate == home or gate == hamlets[0] else 1)
        for offset in offsets:
            cells[gate + offset] = gate
    Footprints.clear_perimeter(terrain, cells)
    return terrain
