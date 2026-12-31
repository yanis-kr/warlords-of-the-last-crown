# Authoritative battle playback contract

TAD §§12.5–12.6, issues #295 and #296.

Capture the report returned by the committed attack, or the entries in the movement response's `reports` array for interceptions. These are ordered as resolved. A direct attack can also include a following `interceptions` array. A targeted approach can carry both `battle` and `reports`; when `battle` is an entry in `reports`, play that entry just once.

A report with `playback_version == 1` is a recursively read-only snapshot. Cinematic, normal, fast and instant playback all use the same report. Timing, skipping and closing only change presentation. An undefended capture can have a result and no rounds.

- Existing fields retain their meaning. `rounds` includes the exact luck multipliers, raw outgoing attacks, and incoming actual HP removed, troop losses and fallen hero IDs on both sides. Both sides attack from their start-of-round force. `initial`, the survivors, `outcome`, and capture fields describe the resolved battle; casualty recovery and stranding can change net survivors after round losses. `saved_troops` and each side's optional `stranded_hero_ids` explain those adjustments.
- The first round has `first_strike`, `"attacker"` or `"defender"`, when only that side has a Supreme Commander (#892). The other side's raw attack of that round is then 0. The field is absent otherwise.
- Every new live round includes `details`. The attack field `effective_attack` is the exact pre-luck value. `attacker_left` and `defender_left` inside details contain `troops` counts and `hero_ids` after simultaneous damage, before recovery or stranding. Each side's attack detail contains `ordinary_base`, `troop_bonus`, `hero_attack` and the base and artifact personal attack values by hero ID in `hero_attacks`. Outgoing raw damage is `(ordinary_base × (1 + troop_bonus) + hero_attack) × luck_multiplier`.
- Each side's defense detail has `troop_bonus`, `wall_defense` and `targets` keyed by troop type or numeric hero ID in exposure order. Each target records base and artifact defense, the effective `durability_factor` used, and `raw_consumed` across all units of that target in the round. Overkill is excluded. Divide each target's raw consumption by its factor to get its portion of HP removed. The ordinary troop bonus does not multiply hero defense.
- Attack and defense detail each optionally include the `commander` whose combined bonus was applied, with the hero ID and the class, learned, artifact, milestone and siege contributions. Behind City Walls each of the two also has `wall_bonus`, the part of `troop_bonus` that comes from the walls and not from a hero (#926). Omitted commander means that no hero adds to the troop modifier; it is then zero, or the `wall_bonus` alone. Older reports may stop detailed modifiers after 128 rounds. Terrain affects stranding and has no numeric combat multiplier.
- Optional `rewards` gives gold and XP actually awarded. `reward_faction` and `reward_experience_by_hero` identify recipients for those rewards. First-capture XP and its recipients are separate in `capture_experience` and `capture_experience_by_hero`. Optional `artifact_recovery` records the recipient and items recovered from the battle and any first-recovery Crown XP by relic and hero. Alternatively, `artifact_drop` records the tile and items when no hero could receive them. Interception rewards are included after the full group of required battles resolves.
- Treat missing or unsupported `playback_version` as a legacy report. Display its existing facts and mark absent details unavailable. Use the same fallback for a round beyond `detailed_rounds`. Do not derive missing detail from current campaign state.

Saved audience history keeps a bounded projection. Oversized entries retain the outcome with `rounds_unavailable`. A campaign saved before the attack regenerates an equivalent report when the same command is executed. Loading committed results grants no additional rewards.

## Post-battle movement receipt

`Battle.attacker_movement_units(report, viewer_faction)` returns the surviving
attacking army's exact remaining movement in engine units at resolution, before
any separate interception or later command. Use `Movement.UNITS_PER_POINT` to
display movement points. The accessor returns null for other audiences, a
destroyed attacker or a legacy receipt. Keep the existing report audience when
rendering or retaining a report.

## Starting Army Power (#675)

Read optional top-level integer fields `attacker_power` and `defender_power` from the committed report or the Journal entry's `payload`. Roles follow the attack, including when the computer initiated it. Each encounter snapshots both forces with `Battle.army_power(force).total` before resolution. A settlement includes the participating visiting army and garrison. Walls, terrain, siege effects and rolled luck do not change these totals.

The live command result is for the acting attacker. For another participant use their own projected history. Each participant sees their own total and the opposing total only if the opposing force began without heroes. Hero equipment stays private even after a casualty. Interceptions each use their own starting roster. These fields survive omitted rounds and do not require replay events.

Check field presence independently. Zero is a real value for an empty force. Hidden and historical values are absent. Never infer missing power from current state, survivors or round data.
