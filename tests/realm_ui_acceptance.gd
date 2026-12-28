extends RefCounted

## The shared look of the management screens (#837) and the parts of an army's movement (#839).
const Heroes = preload("res://scripts/core/heroes.gd")
const Movement = preload("res://scripts/core/movement.gd")
const Shell = preload("res://scripts/ui/responsive_shell.gd")

static func run(check: Callable, tree: SceneTree) -> void:
    _pace(check)
    _colors(check)
    await _shell(check, tree)

static func _hero(id: int, title: String, bonus: int) -> Dictionary:
    var hero := Heroes.create(id, "Warlord", title)
    hero.movement_bonus = bonus
    return hero

static func _pace(check: Callable) -> void:
    var aldric := _hero(1, "Aldric", 1)
    var army := {"troops": {}, "heroes": [aldric], "movement_spent": Vector2i(0, 1)}
    var pace := ArmyPace.describe(army, aldric)
    check.call(ArmyPace.solo_text(pace) == "12 + 1 = 13" and not pace.has_troops and pace.slowest.is_empty() and ArmyPace.slowest_text(pace) == ""
        and pace.army_total == 13, "a hero alone moves 12 and the personal bonus")
    army.troops = {"cavalry": 6}
    pace = ArmyPace.describe(army, aldric)
    check.call(ArmyPace.army_text(pace) == "16 + 1 = 17" and pace.slowest == ["cavalry"], "cavalry alone sets 17")
    army.troops = {"cavalry": 6, "archers": 4, "spearmen": 6, "heavy_shooters": 0}
    army.movement_spent = Vector2i(1, 3)
    var before := army.duplicate(true)
    pace = ArmyPace.describe(army, aldric)
    check.call(ArmyPace.army_text(pace) == "8 + 1 = 9" and ArmyPace.slowest_text(pace) == "Spearmen & Archers · 8",
        "a mixed army moves 9 and both slowest troops are named, a stack of none is not: %s" % ArmyPace.slowest_text(pace))
    check.call(ArmyPace.remaining_text(pace) == "6 / 9" and ArmyPace.solo_text(pace) == "12 + 1 = 13", "what is left stands apart from the daily pace")
    check.call(army == before, "asking changes nothing")
    army.movement_spent = Vector2i(3, 17)
    check.call(ArmyPace.remaining_text(ArmyPace.describe(army, aldric)) == "7.25 / 9", "what is left is what can be spent, in quarter points")
    var lysa := _hero(2, "Lysa", 3)
    army.heroes.append(lysa)
    pace = ArmyPace.describe(army, aldric)
    check.call(pace.personal_bonus == 1 and pace.army_bonus == 3 and pace.army_total == 11 and ArmyPace.bonus_text(pace) == "+3 from Lysa",
        "a stronger companion gives the army's bonus and is named")
    lysa.movement_bonus = 1
    pace = ArmyPace.describe(army, aldric)
    check.call(pace.army_total == 9 and ArmyPace.bonus_text(pace) == "+1 from Aldric & Lysa, counted once", "equal bonuses are not added")
    # Artifacts and ranks count like level-ups, for the bonus and for its source.
    lysa.movement_bonus = 0
    lysa.equipment = {"boots": Heroes.Artifacts.BOOTS}
    pace = ArmyPace.describe(army, lysa)
    var worn := int(Heroes.Artifacts.bonus(lysa, "movement_bonus"))
    check.call(worn > 0 and pace.personal_bonus == worn and pace.army_bonus == maxi(worn, 1) and pace.bonus_heroes.has("Lysa")
        and pace.bonus_heroes.has("Aldric") == (worn == 1), "a worn artifact is a source: %s" % ArmyPace.bonus_text(pace))
    lysa.equipment = {}
    lysa["class"] = "Ranger"
    lysa.level = 20
    pace = ArmyPace.describe(army, aldric)
    check.call(pace.army_bonus == 4 and pace.bonus_heroes == ["Lysa"], "and so is a rank")
    lysa.level = 1
    for hero: Dictionary in army.heroes:
        hero.movement_bonus = 0
    check.call(ArmyPace.bonus_text(ArmyPace.describe(army)) == "", "no bonus, no source")
    var wrong := []
    for troop: String in Movement.TROOPS:
        army.troops = {troop: 1}
        pace = ArmyPace.describe(army)
        if pace.army_total * Movement.UNITS_PER_POINT != Movement.army_allowance(army) or pace.remaining_units != Movement.army_remaining(army):
            wrong.append(troop)
    check.call(wrong.is_empty(), "every troop's pace is the engine's %s" % [wrong])

## WCAG contrast, so the text stays readable on the page and on both buttons.
static func _colors(check: Callable) -> void:
    var weak := []
    for pair: Array in [[RealmUi.TEXT, RealmUi.PAGE_TOP], [RealmUi.QUIET, RealmUi.PAGE_TOP], [RealmUi.GOLD, RealmUi.PAGE_TOP], [RealmUi.GOOD, RealmUi.PAGE_TOP],
            [RealmUi.BAD, RealmUi.PAGE_TOP], [RealmUi.WARN, RealmUi.PAGE_TOP], [RealmUi.GOLD, RealmUi.PLATE], [RealmUi.QUIET, RealmUi.PLATE_DOWN],
            [RealmUi.ON_GOLD, RealmUi.GOLD_FILL], [RealmUi.ON_GOLD, RealmUi.WARN]]:
        if _contrast(pair[0], pair[1]) < 4.5:
            weak.append(pair)
    check.call(weak.is_empty(), "every text color has a contrast of at least 4.5 %s" % [weak])

static func _contrast(first: Color, second: Color) -> float:
    var light := maxf(_light(first), _light(second))
    return (light + 0.05) / (minf(_light(first), _light(second)) + 0.05)

static func _light(color: Color) -> float:
    var line := color.srgb_to_linear()
    return 0.2126 * line.r + 0.7152 * line.g + 0.0722 * line.b

static func _shell(check: Callable, tree: SceneTree) -> void:
    var plain := Shell.new()
    var realm := Shell.new()
    for shell: Shell in [plain, realm]:
        tree.root.add_child(shell)
        shell.use_mockup_header(func() -> void: pass)
    realm.use_realm_style()
    await tree.process_frame
    check.call(realm.page.get_theme_stylebox("panel") == RealmUi.page_style() and plain.page.get_theme_stylebox("panel") != RealmUi.page_style(),
        "only a screen that asks for it gets the new page")
    check.call(realm.back_button.size.y >= 44.0 and realm.back_button.get_theme_stylebox("normal").bg_color == RealmUi.PLATE
        and realm.close_button.get_theme_stylebox("focus").border_color == Color.WHITE, "its header is blue, touch-sized and shows the focus")
    var tab := Button.new()
    tab.toggle_mode = true
    RealmUi.style_button(tab)
    var main := Button.new()
    RealmUi.style_button(main, true)
    check.call(tab.get_theme_stylebox("normal").bg_color == RealmUi.PLATE and tab.get_theme_stylebox("pressed").bg_color == RealmUi.GOLD_FILL
        and tab.get_theme_stylebox("hover_pressed").bg_color == RealmUi.GOLD_FILL and tab.get_theme_color("font_pressed_color") == RealmUi.ON_GOLD
        and tab.get_theme_color("font_hover_pressed_color") == RealmUi.ON_GOLD, "the open tab is gold with dark words, also under the pointer")
    check.call(main.get_theme_stylebox("normal").bg_color == RealmUi.GOLD_FILL and main.get_theme_color("font_color") == RealmUi.ON_GOLD
        and main.get_theme_stylebox("pressed").bg_color != RealmUi.GOLD_FILL and main.get_theme_stylebox("disabled").bg_color != RealmUi.GOLD_FILL
        and main.get_theme_stylebox("focus").expand_margin_left > 0.0, "the main action is gold, and its focus ring stands outside it")
    tab.free()
    main.free()
    var fact := RealmUi.Fact.new("Leadership")
    fact.show_change("18", "18")
    var same := fact.value.text
    fact.show_change("18", "30 / 40")
    check.call(same == "18" and fact.value.text == "18 to 30 / 40", "a change is shown in words, an unchanged value once")
    fact.free()
    plain.free()
    realm.free()
