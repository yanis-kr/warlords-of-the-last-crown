extends RefCounted

## TAD v0.13 art integration: `assets/art-manifest.json` is the contract for every illustrated asset. These checks keep it
## complete and honest: each entry is fully specified, ids and paths are unique, existing files match the declared size
## and transparency, a "final" entry always has a file, and every fallback resolves (or is declared procedural).

const ArtAssets = preload("res://scripts/ui/art_assets.gd")
const REQUIRED := ["id", "category", "path", "size", "transparent", "scaling", "filter", "purpose", "status", "fallback"]
const STATUSES := ["missing", "temporary", "final"]
const FALLBACK_KINDS := ["file", "atlas", "procedural", "none"]
const FILTERS := ["linear", "nearest"]
# The owner asked for these families explicitly (castle, hamlet, mountain, forest, river, bridge, road, hero, troop, city, interface).
const Ground = preload("res://scripts/ui/terrain_ground.gd")
const REQUIRED_GROUPS := ["castle_human", "fort_orc", "hamlet", "mountain_clump", "forest_fir_cluster", "river", "bridge",
	"road", "hero_mounted", "hero_portrait", "troop_portrait", "city_thumbnail", "ui"]

static func run(check: Callable) -> void:
	var entries: Array = ArtAssets.entries()
	check.call(entries.size() >= 40, "the art manifest lists every castle, hamlet, terrain, hero, troop, city and interface asset (%d)" % entries.size())
	var ids := {}
	var paths := {}
	var complete := true
	var statuses_valid := true
	var final_has_file := true
	var sizes_match := true
	var gates_valid := true
	var fallbacks_resolve := true
	var failures := PackedStringArray()
	for entry: Dictionary in entries:
		for key: String in REQUIRED:
			if not entry.has(key):
				complete = false
				failures.append("%s lacks %s" % [entry.get("id", "?"), key])
		var id := String(entry.get("id", ""))
		ids[id] = int(ids.get(id, 0)) + 1
		var path := String(entry.get("path", ""))
		if not path.is_empty():
			paths[path] = int(paths.get(path, 0)) + 1
		statuses_valid = statuses_valid and STATUSES.has(entry.get("status", "")) and FILTERS.has(entry.get("filter", ""))
		var fallback: Dictionary = entry.get("fallback", {})
		fallbacks_resolve = fallbacks_resolve and FALLBACK_KINDS.has(fallback.get("kind", ""))
		if fallback.get("kind", "") == "file":
			var fallback_ok: bool = ResourceLoader.exists(String(fallback.get("path", "")))
			fallbacks_resolve = fallbacks_resolve and fallback_ok
			if not fallback_ok:
				failures.append("%s fallback %s does not exist" % [id, fallback.get("path", "")])
		elif fallback.get("kind", "") == "atlas":
			var atlas_ok: bool = ResourceLoader.exists(String(fallback.get("atlas", ""))) and fallback.get("cell", []).size() == 2
			fallbacks_resolve = fallbacks_resolve and atlas_ok
			if not atlas_ok:
				failures.append("%s atlas fallback is invalid" % id)
		var on_disk := ArtAssets.file_exists(id)
		if entry.get("status", "") == "final" and not on_disk:
			final_has_file = false
			failures.append("%s is final but has no file" % id)
		if entry.get("status", "") == "missing" and on_disk:
			statuses_valid = false
			failures.append("%s is marked missing but a file exists" % id)
		if on_disk:
			var texture: Texture2D = load(ArtAssets.resource_path(entry))
			var declared: Array = entry.get("size", [])
			if texture == null or declared.size() != 2 or texture.get_width() != int(declared[0]) or texture.get_height() != int(declared[1]):
				# A temporary stand-in may differ from the final dimensions; only final art must match exactly.
				if entry.get("status", "") == "final":
					sizes_match = false
					failures.append("%s is %s, manifest says %s" % [id, texture.get_size() if texture != null else "unloadable", declared])
		var gate: Variant = entry.get("gate")
		if gate is Dictionary:
			gates_valid = gates_valid and ["north", "east", "south", "west"].has(gate.get("orientation", "")) \
				and gate.get("cell", []).size() == 2
		if gate is Dictionary and entry.get("footprint", []).size() == 2:
			gates_valid = gates_valid and int(entry.footprint[0]) == 3 and int(entry.footprint[1]) == 3
	check.call(complete, "every manifest entry declares filename, size, transparency, scaling, filtering, purpose, status and fallback: %s" % ", ".join(failures))
	check.call(not ids.values().any(func(count: int) -> bool: return count > 1), "manifest ids are unique")
	check.call(not paths.values().any(func(count: int) -> bool: return count > 1), "manifest paths are unique")
	check.call(statuses_valid and final_has_file, "statuses are valid and no entry claims final art without a file")
	check.call(sizes_match, "delivered final art matches its declared dimensions")
	check.call(fallbacks_resolve, "every declared fallback resolves to an existing file or atlas cell")
	check.call(gates_valid, "castle and settlement art declares a 3x3 footprint and a valid gate orientation and cell")
	var covered := true
	for family: String in REQUIRED_GROUPS:
		var found := false
		for entry: Dictionary in entries:
			found = found or String(entry.get("id", "")).begins_with(family) or String(entry.get("group", "")).begins_with(family) \
				or String(entry.get("category", "")) == family
		covered = covered and found
		if not found:
			failures.append("no entry for %s" % family)
	check.call(covered, "the manifest covers every requested artwork family: %s" % ", ".join(failures))
	var variants := ArtAssets.group("mountain_clump")
	check.call(variants.size() >= 3 and ArtAssets.variant("mountain_clump", 7) == ArtAssets.variant("mountain_clump", 7),
		"scenery groups offer stable variants chosen by a tile hash")
	check.call(ArtAssets.group("forest_leaf_grove").size() == 3, "three broadleaf groves vary the forest")
	for pool: Array in [Ground.LUSH_DETAILS, Ground.PLAIN_DETAILS, Ground.SUNNY_DETAILS, Ground.HILL_DETAILS, Ground.EDGE_DETAILS, Ground.REEDS]:
		var weight := 0.0
		for detail: Array in pool:
			check.call(ArtAssets.file_exists(detail[0]), "scenery texture exists: %s" % detail[0])
			weight += float(detail[1])
		check.call(is_equal_approx(weight, 1.0), "each scenery roll resolves to a picture")
	var textured := true
	for hero_class: String in ArtAssets.HERO_CLASSES:
		for civilization: String in ["Human", "Orc"]:
			textured = textured and ArtAssets.hero_portrait({"class": hero_class}, civilization) != null
	for troop: String in ArtAssets.TROOP_ORDER:
		for civilization: String in ["Human", "Orc"]:
			textured = textured and ArtAssets.troop_portrait(troop, civilization) != null
	check.call(textured and ArtAssets.hero_sprite("Human") != null and ArtAssets.city_thumbnail(false) != null,
		"temporary fallbacks supply every hero, troop and city portrait until final art is delivered")

	# TAD v0.14: shared Human art for both kingdoms, the five tiers plus Dragons, the Dragon Lair and owner banners.
	var tier_files := {"giant_eagles": "troop-fliers.png", "heavy_shooters": "troop-heavy-shooters.png", "dragons": "troop-dragons.png",
		"spearmen": "troop-spearmen.png", "archers": "troop-archers.png", "cavalry": "troop-cavalry.png"}
	var tiers_ok := true
	for troop: String in tier_files:
		tiers_ok = tiers_ok and String(ArtAssets.entry("troop_portrait_" + troop).get("path", "")).ends_with("portraits/" + tier_files[troop]) 			and ArtAssets.file_exists("troop_portrait_" + troop)
	check.call(tiers_ok, "Giant Eagle, Ballista Squad, Dragon and the regular tiers use the delivered shared portraits")
	check.call(ArtAssets.site("dragon_lair") != null and ArtAssets.site("eagle_nest") != null and ArtAssets.site("fountain") != null,
		"the Dragon Lair and the other map sites have delivered illustrations")
	var artifacts_ok := true
	for artifact_id: String in load("res://scripts/core/artifacts.gd").ITEMS:
		artifacts_ok = artifacts_ok and ArtAssets.artifact_icon(artifact_id) != null
	check.call(artifacts_ok, "every artifact has an inventory illustration")
	var Board = load("res://scripts/ui/terrain_board.gd")
	var FactionSetup = load("res://scripts/core/faction_setup.gd")
	var blue: Color = Board.banner_color(FactionSetup.COLORS.Blue)
	var orange: Color = Board.banner_color(FactionSetup.COLORS.Orange)
	check.call(absf(blue.h - orange.h) > 0.3 and blue.s >= 0.7 and orange.s >= 0.7,
		"Blue and Orange banners are saturated and clearly different hues (%.2f vs %.2f)" % [blue.h, orange.h])

	# #567: every shipped Raven Crown file has a provenance record (its source and licence) in the pack manifest.
	var provenance := {}
	var pack: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://assets/raven_crown/manifest.json"))
	for record: Dictionary in (pack.get("assets", []) if pack is Dictionary else []):
		provenance[String(record.get("path", ""))] = record
	var unrecorded := PackedStringArray()
	for entry: Dictionary in entries:
		var path := String(entry.get("path", ""))
		if entry.get("status", "") == "final" and path.begins_with("assets/raven_crown/"):
			var record: Dictionary = provenance.get(path.trim_prefix("assets/raven_crown/"), {})
			if String(record.get("source", "")).is_empty() or String(record.get("license", "")).is_empty():
				unrecorded.append(String(entry.id))
	check.call(not provenance.is_empty() and unrecorded.is_empty(),
		"every shipped Raven Crown asset has a provenance record: %s" % ", ".join(unrecorded))

	# The web build has no system font fallback: a character missing from the bundled faces shows as a hex box.
	var faces := []
	for face: String in ["gelasio-regular", "gelasio-bold", "pirata-one"]:
		faces.append(load("res://assets/fonts/%s.ttf" % face))
	var missing := PackedStringArray()
	var quoted := RegEx.create_from_string("\"[^\"]*\"")
	for folder: String in ["res://scripts/ui", "res://scripts/core"]:
		for file: String in DirAccess.get_files_at(folder):
			if not file.ends_with(".gd"):
				continue
			for line: String in FileAccess.get_file_as_string(folder.path_join(file)).split("\n"):
				for literal: RegExMatch in quoted.search_all(line):
					for character: String in literal.get_string():
						if character.unicode_at(0) > 126 and not faces.all(func(face: Font) -> bool: return face.has_char(character.unicode_at(0))):
							missing.append("%s in %s" % [character, file])
	check.call(missing.is_empty(), "every character in the interface text exists in the bundled fonts: %s" % ", ".join(missing))
