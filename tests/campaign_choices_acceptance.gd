extends RefCounted
## Campaign choices of a new Extra Small game (#609): kingdom, difficulty and who starts all change the real campaign.

const Game = preload("res://scripts/core/game_state.gd")
const CampaignSave = preload("res://scripts/core/campaign_save.gd")
const ComputerOpponent = preload("res://scripts/core/computer_opponent.gd")

static func configured(human: int, first: int, difficulty: int) -> Game:
	var seats: Array[Dictionary] = [
		{"color": "Blue", "civilization": "Human"},
		{"color": "Orange", "civilization": "Human"},
	]
	seats[2 - human].ai_difficulty = difficulty
	var game := Game.new(1, 42)
	return game if game.reset(first, Game.EXTRA_SMALL, seats) else null

static func run(check: Callable) -> void:
	for human in [1, 2]:
		for first in [1, 2]:
			for difficulty: int in Game.AiDifficulty.values():
				_campaign(check, human, first, difficulty)

static func _campaign(check: Callable, human: int, first: int, difficulty: int) -> void:
	var rival: int = 3 - human
	var label := "human seat %d, seat %d starts, difficulty %d" % [human, first, difficulty]
	var game := configured(human, first, difficulty)
	check.call(game != null, "a campaign starts: " + label)
	if game == null:
		return
	var hard: bool = difficulty == Game.AiDifficulty.HARD
	check.call(game.player == first and game.day == 1 and game.is_computer_turn() == (first == rival)
		and game.ai_difficulties == {rival: difficulty} and game.first_player() == first,
		"the chosen side starts and only the rival is a computer: " + label)
	check.call(game.factions[human].color == ["Blue", "Orange"][human - 1]
		and game.selected_army(human).tile == game.factions[human].capital.tile
		and game.factions[human].gold == 400 and game.factions[rival].gold == (1000 if hard else 400),
		"the player keeps their own color, castle and gold: " + label)
	var opening := game.snapshot()
	if first == rival:
		ComputerOpponent.play_turn(game)
		check.call(game.player == human and game.day == 1 and not game.is_computer_turn(),
			"after the computer opens, the player still has day 1: " + label)
		check.call(game._explored[human] == opening._explored[human],
			"the computer's opening does not uncover the player's map: " + label)
	check.call(game.end_turn(human) and game.is_computer_turn() and game.day == (2 if first == rival else 1),
		"the day changes when the starting side is next: " + label)
	var path := "user://campaign-choices-%d.save" % Time.get_ticks_usec()
	check.call(CampaignSave.write(game, true, path) == OK, "the campaign can be saved: " + label)
	var saved := CampaignSave.read(path)
	DirAccess.remove_absolute(path)
	check.call(saved.error == OK and saved.state.snapshot() == game.snapshot() and saved.state.first_player() == first
		and saved.state.ai_difficulties == {rival: difficulty}, "a save keeps the choices: " + label)
	if saved.error != OK:
		return
	ComputerOpponent.play_turn(saved.state)
	check.call(saved.state.player == human and saved.state.day == 2, "the restored campaign goes on: " + label)
