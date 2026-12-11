extends RefCounted

const HELM := "helm_of_sovereignty"
const IRON_HELM := "iron_helm"

const ITEMS := {
    HELM: {"name": "Helm of Sovereignty", "slot": "helmet", "ultimate": true},
    IRON_HELM: {"name": "Iron Helm", "slot": "helmet", "ultimate": false},
}

static func receive(hero: Dictionary, artifact_id: String) -> void:
    var item: Dictionary = ITEMS[artifact_id]
    var equipped: Dictionary = hero.equipment
    var current: String = equipped.get(item.slot, "")
    if current.is_empty():
        equipped[item.slot] = artifact_id
    elif item.ultimate and not ITEMS[current].ultimate:
        hero.backpack.append(current)
        equipped[item.slot] = artifact_id
    else:
        hero.backpack.append(artifact_id)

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

static func receive_all(heroes: Array, items: Array) -> void:
    var recipient: Dictionary = heroes.front()
    for hero: Dictionary in heroes:
        if hero.id < recipient.id:
            recipient = hero
    for artifact_id: String in items:
        receive(recipient, artifact_id)
