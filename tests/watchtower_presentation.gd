extends SceneTree

## Standalone projection fixtures until the engine contract is implemented (#759).
const PanelView = preload("res://scripts/ui/watchtower_panel.gd")
const Sighting = preload("res://scripts/ui/watchtower_sighting.gd")
const Marker = preload("res://scripts/ui/watchtower_marker.gd")
const Assets = preload("res://scripts/ui/art_assets.gd")
var errors := 0

func _init() -> void:
    run.call_deferred()

func verify(ok: bool, label: String) -> void:
    if not ok:
        push_error(label)
        errors += 1

func run() -> void:
    for variant in ["mountain", "island"]:
        verify(Assets.texture("site_watchtower_" + variant) != null, variant)
    var view := PanelView.new()
    root.add_child(view)
    view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    var orders := []
    view.transfer_requested.connect(func(id: String, quantity: int, to_army: bool) -> void:
        orders.append([id, quantity, to_army]))
    # Deliberately arbitrary values. The projection, not the UI, determines both limits.
    var data := {"used": 4, "free": 33, "maximum": 37, "stationed": {"archers": 2},
        "available": {"spearmen": 8, "dragons": 1}, "post_limits": {"spearmen": 3},
        "retrieve_limits": {"archers": 1}}
    view.present(data, 7)
    var tiles := view.roster.find_children("*", "Button", true, false)
    verify(tiles.size() == 3 and tiles[2].disabled and view.capacity.text.contains("4 / 37")
        and view.capacity.text.contains("+7"), "only projected values and limits")
    tiles[1].pressed.emit()
    view.picker.preset_all.pressed.emit()
    view.action.pressed.emit()
    view.action.pressed.emit()
    verify(orders == [["spearmen", 3, false]], "station once, await refreshed state")
    view.present(data, 7)
    view.roster.find_children("*", "Button", true, false)[0].pressed.emit()
    view.action.pressed.emit()
    verify(orders.back() == ["archers", 1, true], "retrieve")
    view.present({}, 0)
    verify(not view.visible and view.capacity.text.is_empty(), "handoff")
    var warning := Sighting.new()
    root.add_child(warning)
    var seen := []
    warning.location_requested.connect(func(tile: Vector2i) -> void: seen.append(tile))
    var report := {"day": 7, "faction": 2, "size": "large", "direction": Vector2i.LEFT,
        "tile": Vector2i(6, 9), "troop": "archers"}
    warning.present(report, "Orange Kingdom")
    report.tile = Vector2i.ZERO
    warning.get_child(-1).pressed.emit()
    verify(seen == [Vector2i(6, 9)] and warning.get_child(1).text.contains("west"), "dated location")
    report.troop = ""
    report.direction = Vector2i.ZERO
    warning.present(report, "Orange Kingdom")
    verify(warning.get_child(1).text == "Orange Kingdom · Large force", "do not infer hero count or direction")
    warning.present({}, "")
    verify(not warning.visible and warning.get_child_count() == 0, "clear observation")
    print("Watchtower presentation failures: ", errors)
    quit(errors)
