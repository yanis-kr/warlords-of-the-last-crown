extends RefCounted

## #719: the corner ornaments of a parchment sheet keep their shape, whatever the size of the sheet.

const RavenTheme = preload("res://scripts/ui/raven_theme.gd")
const ParchmentPage = preload("res://scripts/ui/parchment_page.gd")

static func run(check: Callable) -> void:
    check.call(RavenTheme.panel_style("parchment") is ParchmentPage and RavenTheme.page_style() is ParchmentPage,
        "every parchment panel uses the sheet that keeps its ornaments")
    for size: Vector2 in [Vector2(360, 1600), Vector2(360, 256), Vector2(350, 84), Vector2(90, 120), Vector2(1200, 60)]:
        var points := ParchmentPage.grid(Rect2(Vector2(5, 7), size), ParchmentPage.corner_of(size))
        var square := true
        # The first and the last corner point of each row and column: 0-5, 2-7, 8-13 and 10-15 span the ornaments.
        for pair: Vector2i in [Vector2i(0, 5), Vector2i(2, 7), Vector2i(8, 13), Vector2i(10, 15)]:
            var span := points[pair.y] - points[pair.x]
            square = square and is_equal_approx(span.x, span.y) and span.x > 0.0 and span.x <= ParchmentPage.CORNER
        check.call(square, "the ornaments are as wide as high on a sheet of %s" % size)
        check.call(points[5].x < points[6].x and points[5].y < points[9].y, "the ornaments do not meet on a sheet of %s" % size)
    check.call(ParchmentPage.corner_of(Vector2(360, 1600)) == ParchmentPage.CORNER, "a long sheet has them at full size")
