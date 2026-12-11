extends RefCounted

const HELM := "helm_of_sovereignty"

const ITEMS := {
    HELM: {"name": "Helm of Sovereignty", "slot": "helmet", "ultimate": true},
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
