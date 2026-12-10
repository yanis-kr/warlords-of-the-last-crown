extends RefCounted

const Scenario = preload("res://scripts/core/extra_small_scenario.gd")

var map_size := Scenario.MAP_SIZE
var factions: Dictionary
var player: int
var day: int
var _first_player: int

func _init(first_player: int = 1) -> void:
    reset(first_player)

func end_turn(acting_player: int) -> bool:
    if acting_player != player:
        return false

    player = 3 - player
    if player == _first_player:
        day += 1
    return true

func reset(first_player: int) -> void:
    factions = Scenario.create_factions()
    _first_player = first_player if factions.has(first_player) else 1
    player = _first_player
    day = 1
