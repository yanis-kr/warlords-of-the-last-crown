# Stationary encounters

TAD §§4.5, 6.7, 12.6 and 24.4 govern #197. The map uses immutable Vector2i coordinates for group IDs. A group's existing `guardians` roster occupies its object or standalone tile. A `join_offer` remains voluntary. Other groups intercept on the eight neighbouring squares. Direct contact with a group on its own square uses the existing explicit attack command.

## Integration for #184 and #187

- Query `game.known_interceptors(player, step)` for ordered known danger on a proposed step. It reads scouting memory and omits unexplored cells. Query again when approaching. Do not use the authoritative location table to forecast undiscovered groups. A nonempty known zone needs confirmation before committing movement under #187. This query does not authorize any move. Route selection and danger stops belong to #184.
- Movement commands commit the step, then resolve eligible stationary groups in ascending x then y order. A group remains on its own tile. Inaccessible terrain and walls require flying interceptors. The ordinary Battle resolver uses the trigger terrain and campaign battle counter. Each new input is a separate command. A wall interception can consume movement and return the same position.
- Consume `game.last_interceptions` immediately after a successful movement command. Entries are standard battle reports plus `guardian_tile`, `trigger_tile` and `neutral_name`. Explicit attack results also expose follow-up reports in `interceptions` when the attacker survives the initial combat. Playback data is transient. Re-read the acting army after combat because death can change the selected ID.
- Only after all interceptions does a survivor get arrival effects. Wall fallback never invokes arrival. Check the existing interaction queries for rewards. A site's optional `protected_by` array may name several additional stationary groups. The shared lock applies to chest, artifact, fragment, improvement and neutral production commands. Membership is independent of aggression radius. No Extra Small site uses it since 2026-12-22 (issue #604): the chests beside the capitals open on arrival. Counts remain provisional.

The existing campaign snapshot persists locations, surviving troops and origins, attached links, consumed rewards, fallen markers, bags, match seed and battle count. Removed standalone IDs and cleared rosters represent defeated groups. Version 7 saves without links retain their original site data. Resume does not regenerate links or trigger a step.

Run `godot --headless --script res://tests/test_runner.gd`. The deterministic cases are in tests/guardian_acceptance.gd. Existing footprint and campaign suites check objective connectivity and both victory routes.
