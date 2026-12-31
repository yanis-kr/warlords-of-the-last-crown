class_name ArmyPace
extends RefCounted

## Where an army's movement comes from, in parts and in words (#839). Every number is asked from Movement and Heroes, so a
## projected army (a copy with other troops) gives the numbers after a purchase or transfer. Nothing here changes an army.

const Movement = preload("res://scripts/core/movement.gd")
const MovementFormat = preload("res://scripts/core/movement_format.gd")
const Heroes = preload("res://scripts/core/heroes.gd")
const ArtAssets = preload("res://scripts/ui/art_assets.gd")
const SettlementSummary = preload("res://scripts/ui/settlement_summary.gd")
const MovementRing = preload("res://scripts/ui/movement_ring.gd")

## `hero` is the one being shown; {} leaves the personal part at the best hero of the army.
## All values are whole movement points except remaining_units, the quarter points that can be spent, and `ring`, which is
## for drawing a bar like the one on the map. There is no visibility check: pass only armies that the viewer may see.
static func describe(army: Dictionary, hero: Dictionary = {}) -> Dictionary:
    var troops: Dictionary = army.get("troops", {})
    var heroes: Array = army.get("heroes", [])
    var personal := Heroes.highest(heroes if hero.is_empty() else [hero], "movement_bonus")
    var base_units := Movement.allowance(troops)
    var present := troops.keys().filter(func(troop: String) -> bool: return troops[troop] > 0)
    var slowest: Array[String] = []
    for troop: String in ArtAssets.ranked(present):
        if Movement.TROOPS[troop].points * Movement.UNITS_PER_POINT == base_units:
            slowest.append(troop)
    var bonus := Heroes.highest(heroes, "movement_bonus")
    var givers: Array[String] = []
    if bonus > 0:
        for candidate: Dictionary in heroes:
            if Heroes.highest([candidate], "movement_bonus") == bonus:
                givers.append(str(candidate.name))
    var whole := {"troops": troops, "heroes": heroes, "movement_spent": army.get("movement_spent", Vector2i(0, 1))}
    if army.has("troop_spent"):
        whole.troop_spent = army.troop_spent
    @warning_ignore("integer_division")
    return {
        "solo_base": Movement.INDEPENDENT_HERO_POINTS, "personal_bonus": personal,
        "solo_total": Movement.INDEPENDENT_HERO_POINTS + personal,
        "has_troops": not present.is_empty(), "army_base": base_units / Movement.UNITS_PER_POINT,
        "slowest": slowest, "army_bonus": bonus, "bonus_heroes": givers,
        "army_total": Movement.army_allowance(whole) / Movement.UNITS_PER_POINT,
        "remaining_units": Movement.army_remaining(whole), "ring": MovementRing.describe(whole),
    }

static func solo_text(pace: Dictionary) -> String:
    return "%d + %d = %d" % [pace.solo_base, pace.personal_bonus, pace.solo_total]

static func army_text(pace: Dictionary) -> String:
    return "%d + %d = %d" % [pace.army_base, pace.army_bonus, pace.army_total]

static func remaining_text(pace: Dictionary) -> String:
    return "%s / %d" % [MovementFormat.from_units(pace.remaining_units), pace.army_total]

## "Spearmen & Archers · 8": every troop that holds the army back, or "" without troops.
static func slowest_text(pace: Dictionary) -> String:
    if pace.slowest.is_empty():
        return ""
    var names := PackedStringArray()
    for troop: String in pace.slowest:
        names.append(SettlementSummary.troop_name(troop, ""))
    return "%s · %d" % [_joined(names), pace.army_base]

## Who gives the army its bonus. Equal bonuses are named together and count once; "" without a bonus.
static func bonus_text(pace: Dictionary) -> String:
    if pace.bonus_heroes.is_empty():
        return ""
    var names := _joined(PackedStringArray(pace.bonus_heroes))
    if pace.bonus_heroes.size() > 1:
        return TranslationServer.translate("+%d from %s, counted once") % [pace.army_bonus, names]
    return TranslationServer.translate("+%d from %s") % [pace.army_bonus, names]

static func _joined(names: PackedStringArray) -> String:
    if names.size() < 2:
        return "".join(names)
    return ", ".join(names.slice(0, -1)) + " & " + names[-1]
