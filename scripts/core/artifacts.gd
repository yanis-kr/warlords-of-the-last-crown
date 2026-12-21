extends RefCounted

const HELM := "helm_of_sovereignty"
const IRON_HELM := "iron_helm"
const SWORD := "sword_of_dominion"
const RING := "ring_of_abundance"
const SHIELD := "shield_of_eternity"
const ARMOR := "armor_of_the_immortal"
const BOOTS := "boots_of_the_windwalker"
const AMULET := "amulet_of_the_ancients"

const ITEMS := {
    HELM: {"name": "Helm of Sovereignty", "slot": "helmet", "ultimate": true,
        "bonuses": {"leadership": 10}, "description": "+10 leadership"},
    SWORD: {"name": "Sword of Dominion", "slot": "weapon", "ultimate": true,
        "bonuses": {"attack_bonus": 0.20}, "description": "+20% troop attack"},
    RING: {"name": "Ring of Abundance", "slot": "ring", "ultimate": true,
        "bonuses": {"income": 50}, "description": "+50 gold per day"},
    SHIELD: {"name": "Shield of Eternity", "slot": "shield", "ultimate": true,
        "bonuses": {"defense_bonus": 0.15}, "description": "+15% troop defense"},
    ARMOR: {"name": "Armor of the Immortal", "slot": "armor", "ultimate": true,
        "bonuses": {"defense_bonus": 0.10}, "description": "+10% troop defense"},
    BOOTS: {"name": "Boots of the Windwalker", "slot": "boots", "ultimate": true,
        "bonuses": {"movement_bonus": 2}, "description": "+2 movement points"},
    AMULET: {"name": "Amulet of the Ancients", "slot": "amulet", "ultimate": true,
        "bonuses": {"scouting": 2}, "description": "+2 scouting range"},
    IRON_HELM: {"name": "Iron Helm", "slot": "helmet", "ultimate": false,
        "bonuses": {"defense_bonus": 0.03}, "description": "+3% troop defense"},
    "steel_blade": {"name": "Steel Blade", "slot": "weapon", "ultimate": false,
        "bonuses": {"attack_bonus": 0.05}, "description": "+5% troop attack"},
    "guard_shield": {"name": "Guard Shield", "slot": "shield", "ultimate": false,
        "bonuses": {"defense_bonus": 0.05}, "description": "+5% troop defense"},
    "marching_boots": {"name": "Marching Boots", "slot": "boots", "ultimate": false,
        "bonuses": {"movement_bonus": 1}, "description": "+1 movement point"},
    "scout_amulet": {"name": "Scout Amulet", "slot": "amulet", "ultimate": false,
        "bonuses": {"scouting": 1}, "description": "+1 scouting range"},
    "merchant_ring": {"name": "Merchant Ring", "slot": "ring", "ultimate": false,
        "bonuses": {"income": 25}, "description": "+25 gold per day"},
}

static func bonus(hero: Dictionary, attribute: String) -> float:
    var total := 0.0
    for artifact_id: String in hero.get("equipment", {}).values():
        total += ITEMS[artifact_id].bonuses.get(attribute, 0)
    return total

static func receive(hero: Dictionary, artifact_id: String) -> void:
    var item: Dictionary = ITEMS[artifact_id]
    var equipped: Dictionary = hero.equipment
    var current: String = equipped.get(item.slot, "")
    if current.is_empty():
        equipped[item.slot] = artifact_id
    elif _strictly_better(item.bonuses, ITEMS[current].bonuses):
        hero.backpack.append(current)
        equipped[item.slot] = artifact_id
    else:
        hero.backpack.append(artifact_id)

# An automatic replacement is allowed only when every effect is at least as
# beneficial and some effect is strictly better; rarity is not a comparison.
static func _strictly_better(candidate: Dictionary, current: Dictionary) -> bool:
    var attributes := current.keys()
    for attribute in candidate:
        if attribute not in attributes:
            attributes.append(attribute)
    var improved := false
    for attribute in attributes:
        var next: Variant = candidate.get(attribute, 0)
        var previous: Variant = current.get(attribute, 0)
        if typeof(next) not in [TYPE_INT, TYPE_FLOAT] or typeof(previous) not in [TYPE_INT, TYPE_FLOAT]:
            if next != previous:
                return false
        elif next < previous:
            return false
        elif next > previous:
            improved = true
    return improved

static func equip(hero: Dictionary, artifact_id: String) -> bool:
    var index: int = hero.backpack.find(artifact_id)
    if index == -1:
        return false
    hero.backpack.remove_at(index)
    var slot: String = ITEMS[artifact_id].slot
    if hero.equipment.has(slot):
        hero.backpack.append(hero.equipment[slot])
    hero.equipment[slot] = artifact_id
    return true

static func unequip(hero: Dictionary, artifact_id: String) -> bool:
    var slot: String = ITEMS[artifact_id].slot
    if hero.equipment.get(slot) != artifact_id:
        return false
    hero.equipment.erase(slot)
    hero.backpack.append(artifact_id)
    return true

static func transfer(source: Dictionary, recipient: Dictionary, artifact_id: String) -> bool:
    var slot: String = ITEMS[artifact_id].slot
    if source.equipment.get(slot) == artifact_id:
        source.equipment.erase(slot)
    elif source.backpack.has(artifact_id):
        source.backpack.erase(artifact_id)
    else:
        return false
    receive(recipient, artifact_id)
    return true

static func fallen_items(before: Array, survivors: Array) -> Array[String]:
    var living_ids := {}
    for hero: Dictionary in survivors:
        living_ids[hero.id] = true
    var items: Array[String] = []
    for hero: Dictionary in before:
        if not living_ids.has(hero.id):
            items.append_array(hero.get("equipment", {}).values())
            items.append_array(hero.get("backpack", []))
    return items

static func first_hero(heroes: Array) -> Dictionary:
    var recipient: Dictionary = heroes.front()
    for hero: Dictionary in heroes:
        if hero.id < recipient.id:
            recipient = hero
    return recipient
