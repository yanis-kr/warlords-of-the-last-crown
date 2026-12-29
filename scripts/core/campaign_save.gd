extends RefCounted

const GameState = preload("res://scripts/core/game_state.gd")

const PATH := "user://campaign.save"
const MAGIC := 0x574c5443
const FOOTPRINT_VERSION := 7
const TARGETED_ATTACK_VERSION := 8
const ARMY_IDENTITY_VERSION := 9
const CENTERED_GATE_VERSION := 10
const REPORT_HISTORY_VERSION := 11
const CASTLE_3X3_VERSION := 12
const VERSION := CASTLE_3X3_VERSION
const FIRST_VERSION := 1
const HAMLET_VERSION := 2
const SCENARIO_VERSION := 3
const BURIAL_VERSION := 4
const SINGLE_AI_VERSION := 5
const HASH_BYTES := 32
const HEADER_BYTES := 8 + HASH_BYTES
const MAX_BYTES := 2 * 1024 * 1024

static func write(state: GameState, awaiting_handoff: bool, path := PATH, stamp := 0) -> Error:
    var campaign := state.snapshot()
    var validated := GameState.new()
    if not validated.restore_snapshot(campaign, false):
        return ERR_INVALID_DATA
    var cells := GameState.Footprints.build(campaign, state.scenario_id, state.map_size)
    if cells.is_empty() or not GameState.Footprints.valid_positions(campaign, cells) \
            or not GameState.Footprints.connected(campaign.terrain, cells):
        return ERR_INVALID_DATA
    var payload := var_to_bytes({"campaign": campaign, "awaiting_handoff": awaiting_handoff,
        "footprint_cells": cells, "stamp": stamp})
    if payload.size() > MAX_BYTES - HEADER_BYTES:
        return ERR_OUT_OF_MEMORY
    var temporary := path + ".tmp"
    var file := FileAccess.open(temporary, FileAccess.WRITE)
    if file == null:
        return FileAccess.get_open_error()
    file.store_32(MAGIC)
    file.store_32(VERSION)
    file.store_buffer(_digest(payload))
    file.store_buffer(payload)
    file.flush()
    var error := file.get_error()
    file.close()
    if error == OK:
        error = DirAccess.rename_absolute(temporary, path)
    if error != OK:
        DirAccess.remove_absolute(temporary)
    return error

static func read(path := PATH) -> Dictionary:
    var file := FileAccess.open(path, FileAccess.READ)
    if file == null:
        return {"error": FileAccess.get_open_error()}
    var size := file.get_length()
    if size <= HEADER_BYTES or size > MAX_BYTES or file.get_32() != MAGIC:
        return {"error": ERR_FILE_CORRUPT}
    var version := file.get_32()
    if version < FIRST_VERSION or version > VERSION:
        return {"error": ERR_UNAVAILABLE}
    var digest := file.get_buffer(HASH_BYTES)
    var payload := file.get_buffer(size - HEADER_BYTES)
    if payload.size() != size - HEADER_BYTES or _digest(payload) != digest:
        return {"error": ERR_FILE_CORRUPT}
    var data: Variant = bytes_to_var(payload)
    if not data is Dictionary or not data.get("campaign") is Dictionary \
            or not data.get("awaiting_handoff") is bool:
        return {"error": ERR_FILE_CORRUPT}
    if GameState.contains_orcs(data.campaign):
        return {"error": ERR_UNAVAILABLE, "incompatible_campaign": true}
    if version < SCENARIO_VERSION:
        data.campaign.scenario_id = GameState.EXTRA_SMALL
    if version <= SINGLE_AI_VERSION:
        var legacy_ai: Variant = data.campaign.get("computer_faction") if version == SINGLE_AI_VERSION else 0
        if not legacy_ai is int or legacy_ai not in [0, 1, 2]:
            return {"error": ERR_FILE_CORRUPT}
        data.campaign.ai_difficulties = {}
        if legacy_ai != 0:
            data.campaign.ai_difficulties[legacy_ai] = GameState.AiDifficulty.NORMAL
    if version < BURIAL_VERSION:
        match data.campaign.get("scenario_id"):
            GameState.EXTRA_SMALL:
                data.campaign.burial_tile = GameState.Scenario.BURIAL_TILE
            GameState.SMALL:
                data.campaign.burial_tile = GameState.SmallScenario.BURIAL_TILE
            _:
                return {"error": ERR_FILE_CORRUPT}
    if version < HAMLET_VERSION:
        data.campaign.hamlets = {}
    if version < TARGETED_ATTACK_VERSION:
        data.campaign.targeted_attacks = {}
    elif not data.campaign.has("targeted_attacks"):
        return {"error": ERR_FILE_CORRUPT}
    if version < REPORT_HISTORY_VERSION:
        data.campaign.report_history = {}
        data.campaign.next_report_id = 1
    elif not data.campaign.has("report_history") or not data.campaign.has("next_report_id"):
        return {"error": ERR_FILE_CORRUPT}
    if version < CENTERED_GATE_VERSION:
        var campaign: Dictionary = data.campaign
        for field in ["factions", "hamlets", "locations", "terrain"]:
            if not campaign.get(field) is Dictionary:
                return {"error": ERR_FILE_CORRUPT}
        if not campaign.get("scenario_id") is String or not campaign.get("map_size") is Vector2i \
                or not campaign.get("burial_tile") is Vector2i:
            return {"error": ERR_FILE_CORRUPT}
        var old_cells := GameState.Footprints.build(campaign, campaign.scenario_id, campaign.map_size, true)
        if old_cells.is_empty() or not GameState.Footprints.valid_positions(campaign, old_cells):
            return {"error": ERR_UNAVAILABLE}
        if version >= FOOTPRINT_VERSION and data.get("footprint_cells") != old_cells:
            return {"error": ERR_FILE_CORRUPT}
    var restored := GameState.new()
    if not restored.restore_snapshot(data.campaign, version < ARMY_IDENTITY_VERSION, version < CASTLE_3X3_VERSION):
        if version < CASTLE_3X3_VERSION:
            return {"error": ERR_UNAVAILABLE}
        return {"error": ERR_FILE_CORRUPT}
    restored.settle_hero_troops()
    # Saves before 3x3 castles stored 3x2 plots; they are rebuilt (and re-saved) as 3x3.
    if version >= CASTLE_3X3_VERSION and data.get("footprint_cells") != restored.footprint_cells:
        return {"error": ERR_FILE_CORRUPT}
    if data.awaiting_handoff:
        restored.restore_handoff_report()
    var stamp: Variant = data.get("stamp", 0)
    if not stamp is int or stamp <= 0 or stamp > 253402300799999999:
        stamp = FileAccess.get_modified_time(path) * 1000000
    return {"error": OK, "state": restored, "awaiting_handoff": data.awaiting_handoff, "stamp": stamp}

static func _digest(payload: PackedByteArray) -> PackedByteArray:
    var context := HashingContext.new()
    context.start(HashingContext.HASH_SHA256)
    context.update(payload)
    return context.finish()
