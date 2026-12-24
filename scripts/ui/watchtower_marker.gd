extends RefCounted

## Render the public projection only. Fog never inherits the last banner or troop state.
const Art = preload("res://scripts/ui/art_assets.gd")
const Palette = preload("res://scripts/core/faction_setup.gd")
const INK := Color("201924")

static func paint(canvas: CanvasItem, center: Vector2, side: float, tower: Dictionary, colors: Dictionary, far: bool) -> void:
    var owner := int(tower.get("owner", -1))
    var color: Color = Palette.COLORS.get(colors.get(owner, ""), Color.WHITE_SMOKE) if owner > 0 else Color("bcac90")
    var scale := maxf(side, 7.0) if far else side
    var stone := Color("ada392") if owner >= 0 else Color("767584")
    if far:
        var base := Rect2(center - Vector2(.33, .38) * scale, Vector2(.66, .76) * scale)
        canvas.draw_rect(base.grow(1), INK)
        canvas.draw_rect(base, stone)
        canvas.draw_rect(Rect2(center - Vector2(.46, .44) * scale, Vector2(.92, .25) * scale), color)
    else:
        var art := Art.texture("site_watchtower_" + str(tower.get("variant", "mountain")))
        canvas.draw_texture_rect(art, Rect2(center - Vector2.ONE * side / 2, Vector2.ONE * side), false,
            Color.WHITE if owner >= 0 else Color("878794"))
        if owner > 0:
            var flag := PackedVector2Array()
            for point: Vector2 in [Vector2(0,-.46), Vector2(.39,-.49), Vector2(.31,-.41), Vector2(.39,-.34), Vector2(0,-.31)]:
                flag.append(center + point * side)
            canvas.draw_colored_polygon(flag, color)
            flag.append(flag[0])
            canvas.draw_polyline(flag, INK, maxf(1, side*.021), true)
    if owner < 0:
        return
    var badge := center + Vector2(.24,.18) * scale
    var shield := PackedVector2Array()
    for point: Vector2 in [Vector2(-.16,-.15), Vector2(.16,-.15), Vector2(.13,.06), Vector2(0,.18), Vector2(-.13,.06)]:
        shield.append(badge + point * scale)
    canvas.draw_colored_polygon(shield, color if owner > 0 else INK)
    shield.append(shield[0])
    canvas.draw_polyline(shield, INK if owner > 0 else color, maxf(1, scale*.025), true)
    if owner > 0 and not far:
        for signum in [-1, 1]:
            var arm := Vector2(.073, .085*signum)*scale
            canvas.draw_line(badge-arm, badge+arm, INK, maxf(1, scale*.033), true)
