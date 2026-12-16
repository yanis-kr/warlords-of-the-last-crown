extends SceneTree

const Game = preload("res://scripts/core/game_state.gd")
const TerrainBoard = preload("res://scripts/ui/terrain_board.gd")
const OUTPUT := "res://docs/evidence/settlement-rendering-final"
const BUILD_SHA := "3fd94d6ca25cb06b7a76565ccc958278ff06069b"

var records: Array[Dictionary] = []
var layouts: Dictionary = {}
var failures := 0

func _initialize() -> void:
	call_deferred("_capture")

func _capture() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT))
	for scenario: String in Game.SCENARIOS:
		var state = Game.new(1, 297, scenario)
		var matrix_seeds := [297]
		if scenario in [Game.SEEDED_SMALL, Game.STANDARD, Game.LARGE]:
			matrix_seeds = [1, 17, 23, 42, 8901, 9201, 297]
		for matrix_seed: int in matrix_seeds:
			var matrix_state = Game.new(1, matrix_seed, scenario)
			if matrix_state.footprint_cells.size() != matrix_state.settlements().size() * 6:
				_fail("Settlement cell count differs from six per site: %s seed %d" % [scenario, matrix_seed])
			for matrix_settlement: Dictionary in matrix_state.settlements():
				var matrix_cells: Array[Vector2i] = []
				for tile: Vector2i in matrix_state.footprint_cells:
					if matrix_state.footprint_cells[tile] == matrix_settlement.tile:
						matrix_cells.append(tile)
				var matrix_bounds := _bounds(matrix_cells)
				if matrix_cells.size() != 6 or matrix_bounds.size.x * matrix_bounds.size.y != 6 \
						or not ([matrix_bounds.size.x, matrix_bounds.size.y] in [[3, 2], [2, 3]]):
					_fail("Invalid settlement footprint in %s seed %d at %s" % [scenario, matrix_seed, matrix_settlement.tile])
				var matrix_kind := "neutral" if matrix_state.hamlets.has(matrix_settlement.tile) else "capital"
				var matrix_orientation := "rotated" if matrix_bounds.size.y > matrix_bounds.size.x else "horizontal"
				var key := "%s-%dx%d-%s-%s" % [scenario, matrix_state.map_size.x,
					matrix_state.map_size.y, matrix_kind, matrix_orientation]
				if not layouts.has(key):
					layouts[key] = {
						"scenario": scenario,
						"map_size": [matrix_state.map_size.x, matrix_state.map_size.y],
						"settlement": matrix_kind,
						"footprint_size": [matrix_bounds.size.x, matrix_bounds.size.y],
						"orientation": matrix_orientation,
						"seeds": [],
						"placements": 0,
					}
				var summary: Dictionary = layouts[key]
				summary.placements += 1
				if matrix_seed not in summary.seeds:
					summary.seeds.append(matrix_seed)
		var captured_types := {}
		for settlement: Dictionary in state.settlements():
			var gate: Vector2i = settlement.tile
			var cells: Array[Vector2i] = []
			for tile: Vector2i in state.footprint_cells:
				if state.footprint_cells[tile] == gate:
					cells.append(tile)
			if cells.size() != 6:
				_fail("Expected six cells at %s in %s" % [gate, scenario])
				continue
			var bounds := _bounds(cells)
			var kind := "neutral" if state.hamlets.has(gate) else "capital"
			var orientation := "rotated" if bounds.size.y > bounds.size.x else "horizontal"
			if captured_types.has(kind):
				continue
			captured_types[kind] = true
			var capture_kind := kind
			if scenario == "tutorial" and kind == "neutral":
				# The tutorial supplies the only real vertical 2x3 gate. Reuse that
				# six-cell fixture as a castle-art case without changing the engine map.
				state.hamlets.erase(gate)
				state.factions[1].capital = settlement
				capture_kind = "rotated-castle-fixture"
			for visibility_case: String in ["full", "partial", "fog"]:
				var viewports := [[390, 844]]
				if scenario == "standard" and kind == "capital" or scenario == "tutorial" and kind == "neutral":
					viewports.append([844, 390])
				for viewport: Array in viewports:
					await _capture_case(state, gate, cells, bounds, capture_kind, orientation,
						visibility_case, Vector2i(viewport[0], viewport[1]))
	var file := FileAccess.open(OUTPUT + "/manifest.json", FileAccess.WRITE)
	file.store_string(JSON.stringify({"build_sha": BUILD_SHA, "godot": Engine.get_version_info().string,
		"seed": 297, "settlements": layouts.values(), "screenshots": records}, "  "))
	file.close()
	quit(1 if failures else 0)

func _fail(message: String) -> void:
	failures += 1
	push_error(message)

func _capture_case(state, gate: Vector2i, cells: Array[Vector2i],
		bounds: Rect2i, kind: String, orientation: String, visibility_case: String,
		viewport: Vector2i) -> void:
	var target := SubViewport.new()
	target.size = viewport
	target.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(target)
	var board := TerrainBoard.new()
	board.state = state
	board.focus_tile = gate
	board.selected = true
	board.size = viewport
	target.add_child(board)
	state._visible[1].clear()
	state._explored[1].clear()
	if visibility_case == "full":
		for tile in cells:
			state._explored[1][tile] = true
		state._visible[1][gate] = true
	elif visibility_case == "partial":
		for i in 2:
			state._explored[1][cells[i]] = true
		state._visible[1][cells[0]] = true
	await process_frame
	board.queue_redraw()
	await process_frame
	var hit_cells: Array[Vector2i] = []
	board.tile_pressed.connect(func(tile: Vector2i) -> void: hit_cells.append(tile))
	var cell_size: float = board._cell_size()
	for tile: Vector2i in cells:
		if state.tile_visibility(1, tile) == Game.Visibility.UNEXPLORED:
			continue
		var position := board._origin(cell_size) + (Vector2(tile) + Vector2(0.5, 0.5)) * cell_size
		board._press_position = position
		board._finish_pointer(position)
		if hit_cells.is_empty() or hit_cells.back() != tile:
			_fail("Visible footprint cell %s did not hit itself" % tile)
		elif state.footprint_cells.get(hit_cells.back(), hit_cells.back()) != gate:
			_fail("Visible footprint cell %s did not resolve to gate %s" % [tile, gate])
	var device := "portrait" if viewport.y > viewport.x else "landscape"
	var path := "%s/%s-%s-%s-%s-%d-%d.png" % [OUTPUT, state.scenario_id, kind,
		orientation, device, gate.x, gate.y]
	path = path.replace(".png", "-%s.png" % visibility_case)
	var result := target.get_texture().get_image().save_png(ProjectSettings.globalize_path(path))
	if result != OK:
		_fail("Failed to save screenshot %s" % path)
	records.append({
		"build_sha": BUILD_SHA,
		"scenario": state.scenario_id,
		"seed": state.match_seed,
		"map_size": [state.map_size.x, state.map_size.y],
		"settlement": kind,
		"gate": [gate.x, gate.y],
		"footprint_size": [bounds.size.x, bounds.size.y],
		"orientation": orientation,
		"viewport": [viewport.x, viewport.y],
		"cell_size_px": board._cell_size(),
		"overview_cell_size_px": board._overview_cell_size(),
		"camera_focus": [gate.x, gate.y],
		"selected": true,
		"visibility": visibility_case,
		"visible_footprint_cells_hit": hit_cells.size(),
		"screenshot": path,
	})
	root.remove_child(target)
	target.queue_free()
	await process_frame

func _bounds(cells: Array[Vector2i]) -> Rect2i:
	var min_cell := cells[0]
	var max_cell := cells[0]
	for tile: Vector2i in cells:
		min_cell = min_cell.min(tile)
		max_cell = max_cell.max(tile)
	return Rect2i(min_cell, max_cell - min_cell + Vector2i.ONE)
