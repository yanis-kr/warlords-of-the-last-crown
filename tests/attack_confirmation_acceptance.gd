extends RefCounted

const AttackConfirmation = preload("res://scripts/ui/attack_confirmation.gd")
const BattleForecast = preload("res://scripts/ui/battle_forecast.gd")

static func run(tree: SceneTree, check: Callable) -> void:
    var previous_size := tree.root.size
    for viewport: Vector2i in [Vector2i(844, 390), Vector2i(390, 844), Vector2i(834, 1194)]:
        tree.root.size = viewport
        var dialog := AttackConfirmation.new()
        dialog.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
        tree.root.add_child(dialog)
        await tree.process_frame
        var attacker := {"heroes": [{"id": 1, "name": "Alaric"}], "troops": {"spearmen": 12}}
        var forecast := {"enemy": {"troops": {"unknown": [1, 20]}, "heroes": []},
            "difficulty": "moderate", "victory": "uncertain", "defeat": "uncertain", "mutual": "unlikely",
            "loss_risk": "high", "hero_survival": {1: "likely"}}
        dialog.open(attacker, "Northwest army", forecast)
        await tree.process_frame
        var text: String = dialog.visible_text()
        check.call(text.contains("Alaric") and text.contains("Spearmen") and text.contains("Unknown troops")
            and text.contains("1–20") and text.contains("Troop loss risk: High"),
            "attack confirmation displays the supplied poor-tier information at %s" % viewport)
        check.call(dialog.verdict_label.text == "Unknown" and dialog.confirm_button.text == "Attack",
            "a scout who cannot tell the troops apart gives no verdict")
        check.call(text.find("Unknown") < text.find("Defenders") and text.find("Defenders") < text.find("Your army"),
            "the verdict comes first and the defenders precede friendly details in the attack confirmation")
        _check_verdicts(dialog, attacker, check)
        check.call(tree.root.get_visible_rect().encloses(dialog.get_global_rect())
            and dialog.get_global_rect().encloses(dialog.cancel_button.get_global_rect())
            and dialog.get_global_rect().encloses(dialog.confirm_button.get_global_rect())
            and dialog.get_global_rect().encloses(dialog.scroll.get_global_rect()),
            "attack confirmation and actions fit the viewport at %s" % viewport)
        var scale := Vector2(viewport) / tree.root.get_visible_rect().size
        var cancel_size := dialog.cancel_button.size * scale
        var confirm_size := dialog.confirm_button.size * scale
        check.call(cancel_size.x >= 43.5 and cancel_size.y >= 43.5 and confirm_size.x >= 43.5 and confirm_size.y >= 43.5,
            "attack confirmation actions reach approximately 44 rendered pixels at %s" % viewport)
        var canceled := [false]
        dialog.canceled.connect(func() -> void: canceled[0] = true)
        dialog.cancel_button.pressed.emit()
        check.call(canceled[0] and not dialog.visible, "cancel closes the attack confirmation")
        dialog.free()
    tree.root.size = previous_size

## Every category has its own label and color; only the two defeats ask for "Attack Anyway"; nothing shows a percentage.
static func _check_verdicts(dialog: Control, attacker: Dictionary, check: Callable) -> void:
    var labels := {}
    var colors := {}
    var correct := true
    for category: String in BattleForecast.STYLES:
        dialog.open(attacker, "Guard", {"category": category, "tier": 2, "losses": [3, 7], "victory": [40, 60],
            "hero_survival": {1: [70, 90]}, "enemy": {"troops": {"archers": [4, 6]}, "heroes": []}}, [], "", true, true)
        labels[dialog.verdict_label.text] = true
        colors[BattleForecast.color(category)] = true
        var expected := "Attack Anyway" if category in ["likely_defeat", "crushing_defeat"] else "Approach and attack"
        var text: String = dialog.visible_text()
        correct = correct and dialog.confirm_button.text == expected and not text.contains("%") \
            and text.contains("Expected troop losses: 3–7") and text.contains("4–6")
    check.call(labels.size() == 6 and colors.size() == 6, "each battle forecast has its own words and color")
    check.call(correct, "only a likely or crushing defeat asks for Attack Anyway, and no forecast shows a percentage")
    check.call(BattleForecast.category({"tier": 0, "difficulty": "trivial"}) == "unknown"
        and BattleForecast.category({}) == "unknown"
        and BattleForecast.category({"tier": 1, "difficulty": "deadly"}) == "crushing_defeat",
        "a prediction without a category uses the engine's difficulty band, and poor scouting stays unknown")

