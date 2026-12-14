extends RefCounted

const AttackConfirmation = preload("res://scripts/ui/attack_confirmation.gd")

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
        var text: String = dialog.details.text
        check.call(text.contains("Alaric") and text.contains("Spearmen") and text.contains("Unknown: 1–20")
            and text.contains("Victory: Uncertain") and text.contains("all outcomes") == false,
            "attack confirmation displays the supplied poor-tier information and estimates at %s" % viewport)
        check.call(text.find("Troop loss risk: High") < text.find("Enemy information")
            and text.find("Alaric survival: Likely") < text.find("Enemy information"),
            "attack confirmation puts known loss and hero-survival estimates in its opening summary")
        check.call(text.find("Enemy information") < text.find("Your army"),
            "enemy information precedes friendly details in the attack confirmation")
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

