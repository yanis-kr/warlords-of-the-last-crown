extends RefCounted

var player: int = 1
var round_number: int = 1

func end_turn() -> void:
    if player == 1:
        player = 2
    else:
        player = 1
        round_number += 1

func reset() -> void:
    player = 1
    round_number = 1
