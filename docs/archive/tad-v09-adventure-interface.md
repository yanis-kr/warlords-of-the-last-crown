# TAD v0.9 — Adventure Interface and Player Experience

> **History.** This file governs nothing. The rules of the game are in the [TAD](../TAD.md); [the archive](README.md) says where each section went.

- **Status:** Proposed design baseline; awaiting owner approval.
- **Baseline inspected:** `e8e08f96d1194c3d7d4fdae17eb7cda2fed73a45`.
- **Deployment inspected:** Pages manifest `e8e08f96d1194c3d7d4fdae17eb7cda2fed73a45` on 2026-12-16.
- **Scope:** Presentation, interaction, architecture contracts only where verified necessary, backlog consolidation and acceptance. This document does not authorize production implementation.
- **Precedence:** The approved TAD v0.8 remains authoritative until approval. On approval, this document supersedes v0.8 presentation/navigation provisions and unfinished compatible v0.6/v0.7 presentation requirements. Existing v0.8 gameplay rules remain in force.

## 1. Goal and design principles

Make the adventure map the continuous primary interface, with the clarity and interaction quality of a classic turn-based strategy game adapted to touch. Keep the current game rules and deterministic engine authoritative. The change is usability work, not a new gameplay release.

The map opens at campaign start with a valid hero selected and centered. Save/resume restores selected hero and camera where available. Selection is persistent focus, never a camera lock. Pan and focal-point pinch zoom remain free. Recenter is one action. Management and reports return to the same map focus unless its entity ceased to exist. With settlements but no living active heroes, select no hero, keep settlements navigable, and center on the first owned settlement in stable tile order; if neither exists, retain the saved camera or use map center. On invalid selected hero, choose the lowest stable hero ID among valid active heroes.

The following apply throughout: engine rules and knowledge-safe queries own legal actions and information disclosure; existing mechanics remain unchanged; no new faction, combat, campaign, multiplayer or economy systems are introduced; use original or properly licensed art with provenance. Classic HoMM is a usability and visual-quality reference, never a license to reproduce its artwork or distinctive interface.

## 2. Unified map interaction

Remove the separate default map mode from player navigation. Overlay controls on the map. Preserve fog, reachable-range shading, multi-day route preview, persistent movement orders and current encounter/settlement attack confirmations.

### 2.1 Gestures and movement

Use explicit gesture precedence:

1. A short map tap inspects a visible object or sets/updates the destination preview. Tapping a different destination replaces the preview and cannot execute the previous one.
2. A second tap on the same empty legal destination within a bounded double-tap interval executes the current preview. It issues exactly one command. Known attacks, guardian aggression and settlement attacks still use their existing confirmation; the second tap never serves as attack confirmation. (Superseded for the map by v0.14, #562: once the first tap has shown a victory or a close battle, the second tap attacks.)
3. A hero double-tap opens hero details only when the gesture begins and ends on that hero hit target. Otherwise it is interpreted as the map's two-tap destination gesture under the target-hit rules.
4. Pan begins only after a movement threshold. Pinch takes precedence over pan and zooms around its focal point. A drag that starts in a control or scrollable carousel never reaches the map.
5. Modal and scroll-surface touches are contained. Tapping visible occupied objects inspects/selects them; it does not silently issue a move to an occupied cell.

Keep persistent orders beyond current movement allowance. Revalidate every command in the engine. Invalid direction feedback gives a short reason without disclosing hidden occupants or terrain. Protect against repeated command dispatch while one move is resolving.

### 2.2 Permanent eight-direction dial

Keep all eight direction controls permanently visible during normal map play. Reuse the current dial and directional command path. The current center “Done” cell is not a ninth direction; keep its meaning separate if it remains. The dial must remain usable in phone portrait and landscape, respect current movement costs and terrain, retain encounter confirmation, report unavailable movement understandably and avoid duplicate dispatch. Aim for 44 CSS-pixel primary hit areas. Placement must not cover the selected hero, essential map targets, carousel, troop row or status controls.

### 2.3 Responsive map layout concepts

These are structural wireframes, not production UI. Brackets represent touch surfaces; the map owns the remaining viewport. Insets are inside device safe areas.

**Phone portrait (compact controls overlay map):**

```text
┌ safe area ──────────────────────────────┐
│ [Options] [Gold 1,250] [Day 4] [End Turn]│
│ [short recent message]                  │
│                                         │
│              ADVENTURE MAP              │
│    selected hero • routes • objects     │
│                                         │
│ [↖] [↑] [↗]        [recenter]           │
│ [←] [·] [→]                           │
│ [↙] [↓] [↘]                           │
│ [selected shared army troop strip →]    │
│ [heroes: ○ ○ ○ | settlements: ▣ ▣ →]   │
└ safe area ──────────────────────────────┘
```

At 320 CSS pixels, the top bar may use two compact rows or shorten the gold/day labels while keeping all four controls visible and reachable; do not shrink primary hit targets below the practical touch target or sacrifice the map interaction region. Prototype acceptance chooses exact pixel geometry within the non-overlap and safe-area constraints below.

**Phone landscape:** top bar uses a shallow top band; compact dial docks in a lower-left or lower-right map corner that avoids the selected hero; troop strip occupies a bottom band and the horizontally scrollable carousel a second edge or combined lower rail. The map remains visible between overlays. Reflow does not change selection, camera, preview, or scroll position.

**Tablet/desktop:** retain the top status band, map center, persistent roster rail and troop strip. The dial may dock at a corner. Details open as a side panel where width permits and a contained sheet otherwise. No independent presentation implementation by device.

The prototype acceptance must record overlay bounds and assert no hit-target overlap at 320×568, 390×844, 844×390, 768×1024 and 1280×720. Preserve a useful contiguous map interaction region; primary controls remain visible and comfortably reachable. Avoid requiring all controls to fit within one narrow column.

At every viewport profile, assert that all eight dial directions remain visible, independently reachable and dispatch only their intended direction. Assert that horizontal carousel scrolling never pans the map, changes its movement preview or activates an entity; an explicit tap on a carousel entry still performs that entry's selection/open action.

## 3. Permanent status, messages and carousel

### 3.1 Status bar

The persistent top bar shows Options, current available gold, current day and a visually distinct End Turn control. Options contains suitable existing settings and game management. Avoid duplicate treasury or day displays. Respect safe areas and orientation.

### 3.2 Message scroll

Show one short recent event in the upper-left map area. Tap expands a parchment-style scroll downward with full message and recent history; scroll within it, dismiss easily, contain input and preserve map context. Keep authoritative event payloads and retained detailed reports. Do not infer event details from current state or disclose hidden information. In hot-seat, filter history by active player privacy rules.

Messages may cover capture, recruitment, production, construction, artifacts, battle outcome, experience/level eligibility and other engine events.

### 3.3 Dynamic hero/settlement carousel

Replace permanent Manage Army and Kingdom navigation buttons with one horizontally scrollable roster, available on map and management surfaces. Show every valid active hero first and owned settlements afterward, with clear separators and distinctive icons. Add/remove entries with entity lifecycle. Keep stable deterministic ordering: heroes by persistent army number/group then hero ID (unmerged heroes in stable ID order); settlements by stable gate tile. Merged-army members are adjacent. Do not create a presentation-only army identity: use v0.8 persistent faction-local numbers.

Every hero gets an individual recognizable portrait. A merged member displays its shared army number. Selecting a member selects the shared army and that specific hero for inspection. Recruitment, merge, split, death and resurrection update the roster from engine state. Hero portrait movement ring uses the shared army's exact effective remaining/max allowance. Green >6, yellow >2 through 6, red >0 through 2, neutral zero; fractions remain visible. Completion segments and accessible text supplement color; selection highlight is separate.

Settlement icons distinguish capitals and neutral/captured settlements as appropriate and show existing actionable/advisory opportunity status. Reuse engine event generations and dismissal state. One tap on a hero selects and centers its army; one tap on a settlement opens management. Horizontal swipes remain within the carousel and auto-reveal selected entries without map capture.

## 4. Contextual army and hero management

With selected hero, display the shared army's troops on the map without another navigation action. Each unit icon shows recognizable art, current amount and a circular ring that repeats the **shared army** effective remaining movement. Its accessible label must say “Army movement X/Y, shared by all stacks.” Do not present an individual stack as independently movable. Unit base speed, if displayed, is a separate statistic. Fatigue remains the engine's existing origin-batch transfer accounting; no new stack movement state is created. Tapping a unit opens its existing statistics and abilities. Support all troop types and horizontal scroll when necessary. The shared composition appears once even for three heroes.

Double-tapping the selected hero or using visible Hero/Army Details opens the same detail view. For a merged army, use up to three hero tabs. Show name, portrait, class, level, XP progress, existing attributes, artifacts, backpack, pending level choices, shared troops and authoritative strength/movement values. Switching hero changes personal information while the shared army inventory stays fixed. Preserve existing merge, split and exchange behavior and all v0.8 restrictions.

## 5. Settlement management and safe transfers

Show settlement artwork/name, income, defense and capacity, with graphical upper garrison and lower visiting-army troop rows. Provide recruitment, construction, Tavern and relevant existing actions, plus the carousel. Visiting hero tabs change only personal hero details; shared visiting troops remain one inventory. Without a visitor show no artificial army and allow only legal garrison actions. Preserve remote garrison recruitment; prohibit remote troop transfer. Compact rows must remain readable and scroll/stack responsively.

### 5.1 Transfer interaction

Dragging a stack expresses intent to transfer its full stack. Drop opens a quantity dialog with maximum legal amount selected by default. It shows source/destination identities and before/after quantities, a horizontal slider, increment/decrement and min/max shortcuts. OK commits; Cancel leaves state untouched. Tap source then tap destination is an equivalent accessible mobile path. Same-type legal merges are supported.

The engine preview determines legal maximum from available troops, leadership, garrison capacity, destination, locality, existing overcapacity rules and other established constraints. If maximum is zero show authoritative reason. UI drafts never mutate state; on OK revalidate against a fresh snapshot and commit once. Retain fatigue/origin behavior and troop conservation.

Preserve Recruit All, explicit destination, affordability/capacity previews, exclusions and restrictions from v0.8. Distinguish garrison, visiting army and unpurchased reserves. Do not alter economy or production rules.

## 6. Turn safety, reports and artifacts

### 6.1 End Turn and new day

The top button begins the current turn-ending process. If legal movement or actionable un-dismissed settlement opportunities remain, summarize them and offer Keep Playing / End Turn. Advisory opportunities do not repeatedly warn. Respect existing dismissal semantics. The player may proceed despite opportunities.

When all controllable armies exhaust movement, optionally present the same opportunity summary once per player turn. Dismissing it does not interrupt again. Never auto-end; movement exhaustion does not imply all actions are complete.

Disable repeated submissions immediately while a transition is in progress. Review command semantics for a demonstrated race before proposing engine idempotency work; a UI latch/modal is not by itself proof against duplicate state transition. Do not expose outgoing-player information after a hot-seat handoff.

After turn resolution, require explicit acknowledgment before gameplay resumes. Report current day, and where applicable week/day-of-week, gold received/current treasury, restored movement, newly produced reserves by settlement/type/quantity, completed construction and other significant events. Existing week is five days. Production creates recruitment reserves, not garrison troops. Ordinary days use a compact report. Require acknowledgment before map interaction or another turn command; contain touch. Preserve selected hero if valid, otherwise use deterministic fallback. Identify incoming hot-seat player and obey privacy. Retain report in history.

### 6.2 Artifact discovery

When an army reaches a collectible artifact, pause movement and show artwork, name, effects and relevant equipment details. Offer Take / Leave and, for a merged army when applicable, eligible recipient selection. Engine owns legality, recipient and ownership; preserve existing auto-equip/backpack, leadership and Crown rules. After successful pickup offer Continue / View Hero. View Hero opens relevant details and identifies the new artifact; it is not an automatic second full-screen prompt. Define order behavior: preserve the target order only if the authoritative command explicitly marks it resumable and revalidation succeeds; otherwise pause it and require deliberate continuation. Declining must clear/advance the artifact stop so the same tile cannot trap the player. Ultimate relics retain their existing special rules and are not ordinary equipment where prohibited.

### 6.3 Battle results and level-up

After every resolved battle require one explicit acknowledgment. Extend #296's report, not a competing combat presentation system. Preserve Cinematic, Normal, Fast and Instant playback; mode never changes outcome. Show result, participants, ownership and significant consequences; for each side show unit type/icon, initial/killed/survivors and meaningful totals. Use immutable authoritative battle-result payloads, not reconstructed current armies, and maintain fog/scouting disclosure. For each participating friendly hero show actual XP gain, updated progress and pending level eligibility. Also show rewards, artifacts, captures and remaining movement when applicable. Retain report in history.

Show level-up eligibility on the individual hero’s carousel portrait and in hero details. Pending choices persist across turns and save/load. Movement, attacks, offers, recruitment, artifact collection and End Turn use currently applied hero statistics until the player selects a legal upgrade. Mandatory battle acknowledgment and other required reward decisions still apply.

## 7. Settlement footprint investigation

Required visible and engine behavior remains six occupied cells per capital and neutral settlement, using supported 3×2/rotated 2×3 footprint and authoritative gate. Artwork fills the corresponding footprint. Every visible footprint cell selects the gate settlement; movement attacks target legal gate, not wall. Collision, pathfinding, fog visibility, occupancy and save compatibility agree.

Do not assume the reported 1×1 symptom is an engine bug. At inspected main, `scripts/core/footprints.gd` constructs six cells; `campaign_save.gd` persists/validates footprint data; `terrain_board.gd` renders the six-cell grouping and performs gate-based selection. Investigate map generation, old saves/migration, art anchors/scaling, camera scale, hit-test path, viewport and deployed SHA. Issue #297 already targets Orc art distortion. First reproduce on deployed build and representative old/new saves across supported map sizes and settlement types; then assign a correction to #297 or create a separate engine issue only if evidence proves the engine defect. Never scale art alone when collision/selection disagrees.

## 8. Conceptual management/report layouts

**Hero/army details (portrait; for one hero show one hero tab and the same personal/shared sections):**

```text
[back to map]        [Army 2] [movement X/Y]
[Warlord] [Ranger] [Warden]   hero tabs
[portrait/name/class/level] [XP → next level]
[attack] [defense] [leadership] [pending level badge]
[equipped artifacts] [backpack]
[SHARED ARMY: troop icons, quantities, strength]
[Merge] [Split] [Exchange]
[carousel rail: heroes | settlements]
```

**Settlement with three heroes:**

```text
[settlement art/name] [income] [defense] [capacity]
[garrison troop icons and amounts]       upper row
[visiting hero 1] [hero 2] [hero 3]       personal tabs
[one shared visiting army troop row]     lower row
[Recruit] [Build] [Tavern] [carousel]
```

**Transfer dialog:**

```text
Transfer Archers: Garrison → Army 2
Garrison 12 → 0        Army 2 8 → 20
[-] [min ─────●───── max] [+] [Maximum]
[Cancel]                                  [OK]
```

**Expanded message:** parchment overlay at upper-left; recent event list scrolls inside, close button stays visible, map dimmed and input blocked. **New day:** compact centered parchment with day header, grouped production/income/events and single Acknowledge button. **Artifact:** centered art/name/effects, recipient selector if legal, Take/Leave then Continue/View Hero. **Battle:** outcome header, participant sides, compact casualties table and friendly-hero XP/rewards, one Acknowledge. **End-turn warning:** short actionable items plus Keep Playing / End Turn.

## 9. Changed and superseded provisions

Once approved, these earlier presentation directions are replaced or revised:

| Earlier provision | v0.9 disposition |
| --- | --- |
| Separate default map mode and mode-based management navigation | Superseded by continuous map-first adventure interface. |
| Persistent Armies/Cities sidebar and separate Manage entry (#334 / v0.8 §41.4) | Superseded by direct individual hero/settlement carousel and contextual map management. Preserve stable IDs, movement ring thresholds and selection lifecycle. |
| Kingdom Overview as the required route between entities | Superseded for routine switching; existing screen may remain reachable through Options if useful. |
| Directional dial placement/optional control interpretations | Revised: permanent eight-direction dial stays visible (owner-approved); reuse current commands. |
| Army-only movement indicator | Extended to every troop icon, with each troop ring explicitly repeating shared army movement, not independent stack movement. |
| Optional battle report or playback-dismiss behavior | Superseded by mandatory acknowledgment after every battle; playback modes and immutable outcome remain unchanged. |
| Prior end-turn flow without mandatory new-day acknowledgment | Extended with a mandatory day report after resolution. Existing dismissal/opportunity behavior remains. |
| Existing artifact panel-only pickup sequence | Revised to discovery pause and Take/Leave, then Continue/View Hero; engine artifact rules remain. |
| Existing settlement-management two-column assumptions | Revised to upper garrison/lower visiting army, up to three hero tabs and quantity-confirm transfer. Preserve all authoritative commands. |
| v0.6/v0.7 tutorial navigation and screen sequence | Revise tutorial to final v0.9 controls; preserve isolated deterministic save and gameplay. |
| TAD v0.8 engine and gameplay rules | Retained unless a verified contract gap is approved; no general gameplay mechanic is changed. |

### 9.1 TAD sections 24–31 retained

The v0.9 proposal does not revise the rules or campaign intent in TAD §§24, 27–31: exploration rewards and guardians, hero history, turn processing, campaign progression, strategic playstyles and balance requirements remain in force. §§25–26 continue to define the information and legal actions settlement and kingdom management must expose; v0.9 changes how players reach and arrange those actions, as summarized above, while preserving remote-construction and recruitment limits, reserve/garrison/visiting-army distinctions, capacity warnings and hero overview information. Any later rules change requires separate explicit approval and must retain the balance and regression requirements in §31.

Historical requirements and issue evidence remain preserved. Do not reopen closed issues merely because their information is presented differently.

## 10. Engine contract gap analysis

Inspection confirms v0.8 engine work #328 and #330–#333 is closed and integrated through PRs #337, #341, #342 and #344. The existing contract set includes persistent faction-local combined army numbers and membership, shared army movement/fraction, fatigue/origin-aware transfers, explicit-ID legal previews/atomic commits, garrison recruitment destination and allocation, settlement opportunity/dismissal state, settlement footprints/gates, immutable battle event reporting and save compatibility. #334/#335 are closed presentation integrations. Do not reproduce these systems.

| Requirement | Existing authority/evidence | Current gap status | Minimal response if verification finds a gap |
| --- | --- | --- | --- |
| Hero/army identity, grouping, numbering, save migration | #330, PR #337; `game_state.gd`, `campaign_save.gd` | No gap demonstrated. Presentation consumes stable IDs and existing number. | No new issue. Defect only with reproduction and migration test. |
| Shared movement/fatigue and movement ring values | `army_movement`, movement units/fractions; v0.8 management contract | Hero ring supported. Troop ring is same shared army value, not per-stack stamina. | No engine change for repeated shared ring. Add only a read-only field if the UI cannot access existing shared query. |
| Legal troop transfer maximum | #331/#332 contracts and current troop slots; #293 | Engine previews/commit are authoritative; draft dialog needs to consume them. | Presentation integration. Contract issue only if reproducible missing source/destination/result preview or legal maximum. |
| Settlement footprint/gates and save migration | `footprints.gd`, `campaign_save.gd`, `terrain_board.gd`; #297 | Core six-cell model exists; deployed visual symptom unverified. | First diagnose visual/save/deployment. Engine issue only if footprints/collision/gate differ in engine fixture. |
| Recruitment reserves and production | #333, merged PR #344 and current production/recruit APIs | Existing reserve and recruitment contract. Event detail adequacy must be checked for report. | If no immutable per-settlement production event, smallest read-only event result attached to day transition; never infer from current reserve. |
| Opportunities and end turn | #333 and `end_turn`/opportunity APIs; #309 history | Existing optional warning/dismissal contract. Duplicate transition race not demonstrated. | UI transition latch first. Engine idempotency only if command path admits repeated accepted transition. |
| Battle casualties, XP and ownership/rewards | #295/#323 and `battle.gd`, `game_state.gd`; battle report UI | Authoritative event exists. Audit payload snapshots, per-hero XP and retained history against all required fields. | Add only absent immutable fields to event/result; preserve old-save fallback and fog filtering. |
| Pending level-up | `level_up_heroes` and existing level panel | Existing choices persist in hero state; verify carousel/details indicators and deferral. | #404 removes level-up from mandatory action blockers. |
| Artifact pickup/recipient/order continuation | Existing collect and artifact APIs, artifact panel and movement stop handling | Needs interaction-level verification; no missing rule proven. | Use current command; extend result only if eligible recipient or resumable order state is absent. |
| Hot-seat and save/resume | `campaign_save.gd`, existing handoff and privacy tests | Verify report/scroll filtering and selection/camera restoration. | Versioned optional presentation state only if required; avoid save bump for transient state. |

At present, no new engine implementation issue is justified by source inspection. The v0.9 engine epic is a conditional bucket, not duplicate work. Contract changes require current behavior, reproducible example, missing contract, minimal field/command, compatibility and test evidence in a proposal before implementation.

Focused verification was run on baseline `e8e08f96d1194c3d7d4fdae17eb7cda2fed73a45` with Godot 4.7.2 after importing assets: `tests/test_runner.gd` completed with exit code 0. Relevant passing suites exercise management queries, exact movement fractions, merge/split, origin-aware troop and garrison previews, stale-preview rejection, Recruit All, settlement opportunity dismissal, and immutable battle reports. The inspected `GameState` entry points include `army_movement`, `preview_troops`/`transfer_troops`, `preview_garrison_transfer`/`transfer_garrison`, `preview_merge`/`preview_split`, `preview_recruit_all`/`recruit_all`, `recruitment_stock`, and `preview_route`; `ActionQueue` owns `city_opportunities`, `city_opportunity_state` and `dismiss_city`. These APIs support the proposed presentation; no additional v0.9 engine command is assumed.

## 11. Backlog review and reconciliation

Snapshot: 28 open issues and 2 draft PRs (#340 and this documentation PR #355) were present through GitHub API on 2026-12-16; issue counts exclude pull requests. The additional #356 is Agent 2's review-only readiness task for this proposal, not an implementation backlog item. PR #340's latest observed validation check succeeded and deployment was correctly skipped for a draft. It has useful settlement-management screens, Recruit All integration and browser emulation evidence. It remains unmerged and requires independent review, completion of the issue's broader acceptance, and exact deployed acceptance after merge. Preserve its reusable code/tests; revise its scope to feed #336 / the v0.9 settlement slice. Do not require obsolete intermediate screens to finish.

### 11.1 Every open issue

The following table covers the complete 28-issue snapshot, including the separate review task #356.

“Current status” below distinguishes repository code, deployed SHA and the relevant implementation evidence. A verified closed issue stays closed; proposed supersession is never presented as completion.

| Issue | Current state/evidence | v0.9 relationship and disposition | Priority/owner/dependency after approval |
| --- | --- | --- | --- |
| [#127](https://github.com/yanis-kr/warlords-of-the-last-crown/issues/127) | Open optional tutorial pacing/physical controls; no physical evidence asserted. | **Consolidate** unique optional physical tutorial follow-up into #227; close #127 as duplicate only after checklist confirms no unique engineering criteria. | P3 optional, Agent 1 / owner acceptance; #227. |
| [#149](https://github.com/yanis-kr/warlords-of-the-last-crown/issues/149) | Open, blocked online multiplayer prototype. | **Defer unchanged**; outside freeze scope. | Deferred; no v0.9 dependency. |
| [#185](https://github.com/yanis-kr/warlords-of-the-last-crown/issues/185) | Open route/range presentation issue; engine range/route contracts exist. | **Revise/retain** for map route overlay plus two-tap interaction; no engine duplication. | P0 Agent 1; #199/#291. |
| [#187](https://github.com/yanis-kr/warlords-of-the-last-crown/issues/187) | Open encounter/attack presentation; target-specific engine confirmation is merged. | **Revise/retain** to integrate confirmations with two-tap flow and preserve fog/guardian rules. | P0 Agent 1; #185. |
| [#189](https://github.com/yanis-kr/warlords-of-the-last-crown/issues/189) | Open and blocked; guided tutorial contract/scenario exists. | **Revise/retain** for carousel, dial, transfer, report and new-day sequence; remove obsolete screen-specific tutorial work. | P1 Agent 1/1.1; final map and management interactions. |
| [#199](https://github.com/yanis-kr/warlords-of-the-last-crown/issues/199) | Open; merged camera, navigation and warning components, with remaining mobile acceptance. | **Expand/retain** as primary map-first implementation issue, or split bounded carousel only if owner’s epic child structure warrants it; preserve existing code. | P0 Agent 1; #291, #185/#187. |
| [#200](https://github.com/yanis-kr/warlords-of-the-last-crown/issues/200) | Open original art baseline, `agent-ready`; epic #225 also names historical child #221, which is not open and must be inventoried at migration. | **Revise/retain** as visual quality tracking issue; functional art is acceptance dependency, optional decoration is not. | P1 tracking Agent 1; #229/#232-236. |
| [#225](https://github.com/yanis-kr/warlords-of-the-last-crown/issues/225) | Open v0.6 epic; children and prior work contain historical evidence. | **Supersede after migration**, not “completed”; inventory child work and map each live requirement to retained #185/#187/#189/#199/#200/#237 and v0.9 epics. | Close as superseded with replacement links, only after owner approval/migration. |
| [#227](https://github.com/yanis-kr/warlords-of-the-last-crown/issues/227) | Open optional human/physical-device acceptance. | **Retain unchanged**, non-blocking; do not mark passed without actual evidence. | P3 optional. |
| [#229](https://github.com/yanis-kr/warlords-of-the-last-crown/issues/229) | Open representative illustrated terrain; useful original art evidence exists, completion/deployment not verified for all acceptance. | **Revise/retain** only remaining map-quality slice; close as complete only after exact criteria and deployed evidence are checked. | P2 Agent 1; #200. |
| [#230](https://github.com/yanis-kr/warlords-of-the-last-crown/issues/230) | Open natural scenery and decorations; artwork lower priority. | **Defer/retain** as P2 art. | P2 Agent 1; core map first. |
| [#232](https://github.com/yanis-kr/warlords-of-the-last-crown/issues/232) | Open hero/army/monster art; a hero sprite exists. | **Extend/retain** for distinct carousel portraits and troop icons; preserve completed asset provenance. | P1 functional icon slices, Agent 1; #200 and map shell. |
| [#233](https://github.com/yanis-kr/warlords-of-the-last-crown/issues/233) | Open reward/map-object art. | **Extend/retain** for artifact discovery art and identifiable interactive objects. | P1 for functional artifact flow, Agent 1; #296 / Epic D. |
| [#234](https://github.com/yanis-kr/warlords-of-the-last-crown/issues/234) | Open HUD/decorative interface art. | **Revise/retain** for top bar, status/ring iconography, roster and parchment message; no second overlapping UX epic. | P1 functional indicators, P2 decoration, Agent 1; #200/A. |
| [#235](https://github.com/yanis-kr/warlords-of-the-last-crown/issues/235) | Open animations/polish. | **Defer** until interaction acceptance is stable. | P2 Agent 1; after A/B/D. |
| [#236](https://github.com/yanis-kr/warlords-of-the-last-crown/issues/236) | Open mobile readability/performance. | **Revise/retain** for v0.9 layouts and touch bounds, not premature optimization. | P1 Agent 1; shared shell and deployed profiles. |
| [#237](https://github.com/yanis-kr/warlords-of-the-last-crown/issues/237) | Open profile acceptance automation; current browser harness is startup/layout and save tests, not full v0.9 campaign. | **Expand/retain** as primary local/deployed profile infrastructure, with exact-build gameplay tests under #298. | P0 Agent 1/1.1; Epics A-D. |
| [#239](https://github.com/yanis-kr/warlords-of-the-last-crown/issues/239) | Open dependency reevaluation automation. | **Retain unchanged**, useful independent workflow improvement, not v0.9 blocker. | P2 independent, no presentation ownership conflict. |
| [#287](https://github.com/yanis-kr/warlords-of-the-last-crown/issues/287) | Open v0.7 epic; completed child work and evidence remain. | **Supersede after migration**, preserve completed #288–#298 evidence and map unfinished requirements to retained issues/Epic D. Do not claim original scope delivered. | Close as superseded only after owner approval and dependency migration. |
| [#291](https://github.com/yanis-kr/warlords-of-the-last-crown/issues/291) | Open, Agent 1 in progress; responsive shell exists and is used. | **Expand/retain** as shared v0.9 layout foundation and overlays/modal/scroll surfaces. | P0 Agent 1; A before screens. |
| [#293](https://github.com/yanis-kr/warlords-of-the-last-crown/issues/293) | Open, Agent 1 in progress; tap/drag slots, current quantity controls and command contracts exist. | **Extend/retain** for maximum-selected commit dialog and garrison/visitor rows; preserve code and safe command contracts. | P0 Agent 1; B, #333 already integrated. |
| [#294](https://github.com/yanis-kr/warlords-of-the-last-crown/issues/294) | Open construction/Tavern interface; prior panels available. | **Integrate/retain** as settlement management actions under B; avoid a separate settlement screen architecture. | P1 Agent 1; #336 and #291. |
| [#296](https://github.com/yanis-kr/warlords-of-the-last-crown/issues/296) | Open playback/report work; immutable battle event contract merged in #323/#295. | **Extend/retain** mandatory acknowledgment, immutable casualties, per-hero XP, rewards and deferred level-up badge. | P0 Agent 1.1, Agent 1 integration; D, #291. |
| [#297](https://github.com/yanis-kr/warlords-of-the-last-crown/issues/297) | Open Orc settlement visual distortion; engine footprint has six cells in latest source. | **Revise/retain** to diagnose deployed rendering, scaling, anchors, fog, hit testing and old saves; no speculative engine dimensions change. | P1/P2 Agent 1; #200 and footprint tests. |
| [#298](https://github.com/yanis-kr/warlords-of-the-last-crown/issues/298) | Open practice campaign/profile acceptance. | **Revise/retain** deterministic five-day+weekly boundary sequence and final v0.9 flows. | P0 Agent 1.1; A/B/C contract readiness and #237. |
| [#329](https://github.com/yanis-kr/warlords-of-the-last-crown/issues/329) | Open v0.8 presentation epic; #334/#335 closed, #336 open and PR #340 active. | **Supersede after migration**, map #336/#340 useful work to Epic B, #296/#298/#237 to D, retain current assignments until handoff. | Close as superseded after approval; replacements A-D. |
| [#336](https://github.com/yanis-kr/warlords-of-the-last-crown/issues/336) | Open Agent 1 settlement/recruit-all integration; PR #340 draft. | **Expand/retain** as primary Epic B settlement integration; take reusable PR components and finish against merged #333 contracts. | P0 Agent 1; #291/#293/#294/#297. |
| [#356](https://github.com/yanis-kr/warlords-of-the-last-crown/issues/356) | Open, Agent 2 in progress; scoped to readiness evidence for this design PR. | **Review-only, outside implementation backlog**; preserve assignment until its evidence and handoff are recorded, then close under its own acceptance. | Agent 2; no dependency for presentation work unless a reproducible contract gap is found. |

PR [#340](https://github.com/yanis-kr/warlords-of-the-last-crown/pull/340) disposition: **retain and complete, revise to v0.9**. It contains fixture-backed and engine-integrated settlement presentation, two-way integration coverage and emulated phone/tablet/desktop evidence. Preserve its reusable screens/tests and work on its branch. Its latest observed validation succeeded and deployment was skipped because the PR is draft. Remaining items: independent review, full current issue acceptance, and post-merge deployed SHA verification. Relative rework is low to moderate: reposition/recompose the screens and extend interactions, not discard them. Do not modify the active branch as part of this planning PR.

### 11.2 Closed issues, PRs and epic child preservation

The recent merged history establishes that #328 engine epic and #330–#333 are closed, with PRs #337 (identity/strength), #341 (meeting/exchange), #342 (merge/split) and #344 (Recruit All/opportunities). Preserve each acceptance record and use their contracts. Likewise #334/#335 closed via PR #338 and #339 respectively; do not reopen. #327 consolidated v0.8 design; #323 delivered battle events; #309 warning work and #324/#325 selection/integration evidence remain historical input. Review existing close reason and linked commits at migration time rather than changing their status here.

Before closing any superseded epic, enumerate its children, distinguish completed vs unfinished, link every unfinished requirement to a retained issue or A-D, update issue dependencies, verify active PR/assignee ownership, and retain historical comments/PR links. Do not remove old epic or issue records.

### 11.3 Proposed counts and new issues

At snapshot: 28 open issues, plus open PRs #340 and #355. Proposed disposition: 1 candidate duplicate consolidation (#127 → #227); 3 epic closures through supersession (#225, #287, #329); 4 retained unchanged/deferred (#149, #227, #230, #239); 19 other implementation issues retained/revised as the active work and visual/acceptance slices; and review-only #356, which is not part of the implementation backlog. No issue is recommended for closure as completed solely because of v0.9. No new implementation issue is presently justified by demonstrated engine contract gaps. The four proposed v0.9 epics are planning containers, not yet created/active; target after migration is four active epics with those 19 issue workstreams plus retained/deferred items as appropriate. Regenerate counts at migration and inventory all parent/child relations, including closed child #221 and full child trees of #225/#287/#329.

## 12. Epic, ownership and dependency plan

Keep four principal implementation epics after approval; do not split every control into a new issue:

| Epic | Owner | Priority | Issue reuse and boundary |
| --- | --- | --- | --- |
| A — Adventure interface and navigation | Agent 1 | P0 | #199 primary map interface; #185 routes; #187 encounter flow; #291 shared responsive shell. Includes status, carousel, army rings/troop strip, permanent dial, map gestures and hero details. |
| B — Settlement and army management | Agent 1; bounded Agent 1.1 presentation tasks | P0 | #336 primary integration; #293 transfers; #294 build/Tavern; #297 settlement art/footprint diagnosis. Shares common responsive primitives with A; Agent 2 only supplies verified contract corrections. |
| C — Engine contracts and interaction safety | Agent 2 | P0 only for verified blockers | Conditional, initially no child issues. Existing #330–333 contracts are complete. A defect must cite current API behavior, minimal extension and deterministic test. |
| D — Reports, rewards, tutorial and acceptance | Agent 1.1 where practical; Agent 1 integration | P0 reports/new-day; P1 artifact/message/tutorial | #296 reports; #189 tutorial; #237 profile harness; #298 scenario acceptance; #233/#234 functional art as dependencies. |

The dependency graph below distinguishes completed contract foundations, work that can proceed in parallel and the required presentation integration order. A merged label means evidence already on the inspected baseline, not work to repeat.

```mermaid
flowchart TD
  APPROVAL[Owner approves v0.9 and backlog migration]
  C333[#333 contract merged and verified]
  C330[#330 identity and roster contract merged]
  C331[#331 meeting and exchange contract merged]
  C332[#332 merge and split contract merged]
  SHELL[#291 responsive shell]
  MAP[#199 map-first entry, status and permanent dial]
  ROSTER[Carousel and shared troop strip]
  SETTLE[After approval: #293 transfers + #336 settlement + #294 construction/Tavern]
  PR340[Existing #340 branch under #336; unchanged here]
  BINTEGRATE[After approval: integrate reusable PR #340 work into B]
  FOOTPRINT[#297 visual footprint diagnosis]
  REPORT[#296 reports and new-day acknowledgment]
  BROWSER[#237 profile automation]
  CAMPAIGN[#298 deterministic campaign acceptance]
  TUTORIAL[#189 final tutorial update]
  CONTRACT[Agent 2: only a reproduced contract gap]

  C330 --> C331 --> C332
  C333 --> SETTLE
  APPROVAL --> SHELL
  APPROVAL --> FOOTPRINT
  SHELL --> MAP --> ROSTER
  SHELL --> SETTLE
  APPROVAL --> BINTEGRATE --> SETTLE
  PR340 --> BINTEGRATE
  FOOTPRINT -. if visual defect confirmed .-> SETTLE
  C332 --> ROSTER
  C333 --> CONTRACT
  SETTLE --> REPORT
  ROSTER --> REPORT
  SHELL --> BROWSER
  MAP --> BROWSER
  SETTLE --> BROWSER
  REPORT --> CAMPAIGN
  BROWSER --> CAMPAIGN
  MAP --> TUTORIAL
  SETTLE --> TUTORIAL
  REPORT --> TUTORIAL
```

PR #340 is pre-existing work under #336 and is unchanged by this planning PR. It remains subject to its current issue authorization, independent review and checks; the v0.9 proposal does not authorize new work or merging it. After v0.9 approval, coordinate reuse of its components in the settlement slice. The #333 contract is already merged and is a prerequisite for settlement previews, not future Agent 2 implementation. #297 is a diagnostic workstream and blocks settlement integration only if a reproducible footprint/rendering defect affects layout or hit testing.

Keep #200 visual workstream as the single artwork tracking line, not another UX epic. Functional readable hero/unit/settlement icons and interaction cues support A/B at P0/P1; scenery and animation remain P2. Agent 1 owns shared map, roster, shell and presentation integration. Agent 1.1 receives bounded work such as battle report component or deterministic Playwright scenarios on separate branch/worktree, using published fixtures and no simultaneous ownership of shared shell files. Agent 2 owns authoritative contracts and headless tests only. Record handoffs in issues; preserve established ownership until explicit recorded handover.

## 13. Usability and regression acceptance

### 13.1 Interaction targets

| Task | Target |
| --- | --- |
| Switch to visible hero / settlement | One tap |
| See selected army troops | Zero extra taps |
| Open hero details | One button tap or hero double-tap |
| Recenter selected hero | One tap |
| Preview / execute movement | One tap / same destination second tap, plus required encounter confirmation |
| Transfer a full legal stack | Drag and OK; source/destination tap path also available |
| Read recent message | One tap |
| Acknowledge battle/new day | One tap each |
| Return from management | One action |
| Switch directly hero↔settlement | One tap, no overview |

### 13.2 Deterministic multi-day campaign

Use an isolated fixed-seed fixture and legal scripted commands, with stable entity IDs and state checkpoints. Start on fixture day 1 and execute days 1–5 consecutively, acknowledging entry to day 6; this crosses the five-day production boundary exactly once. Cover multiple heroes, shared and independent armies, numbering, recruitment, settlement capture, roster updates, pan/pinch/focal zoom, dial directions, route preview and changed destination, safe two-tap execution, troop transfers and legal limits, weekly production reserves, battle casualties/XP and per-hero results, deferred level-up, artifact take/leave and order handling, end-turn opportunity summary, once-per-turn exhaustion prompt (after dismissal, assert no second automatic interruption for the remainder of that player turn), duplicate submissions, required battle/day acknowledgments, save/resume and legacy migration, hot-seat privacy. Include all cancellation/stale command cases with exact unchanged-state assertions.

Gesture regression: short tap, same-target second tap within interval, alternate target cancellation, drag threshold/pan, pinch precedence/focal stability, carousel scroll isolation, hero double-tap, occupied-object inspection and modal containment. Test known attack second-tap still confirms. Portrait/landscape orientation changes preserve camera, selected hero and draft state.

Battle cases assert event snapshot immutability after subsequent captures/deaths, visible-only disclosure, both casualty sides and totals, hero-specific XP, multiple level thresholds, reward details and playback-mode outcome equivalence. Artifact cases include full backpack/recipient constraints, ultimate relic exclusions and no repeated-tile prompt trap. Settlement tests click all six cells at each orientation, gate, fog-hidden partial footprint, map sizes, legacy saves, and compare renderer/hit target/engine collision. Turn tests race repeated End Turn, stale turn actor, AI transition and incoming hot-seat privacy.

### 13.3 Browser evidence

Extend existing Godot headless rule suites and Playwright infrastructure. At baseline, `/tests/web` has profile smoke and save/upgrade coverage; it does not yet automate the complete map-first, modal/report or five-day sequence. Run local export and exact deployed commit on phone/tablet WebKit, Android Chromium and desktop Chromium; include 320×568, 390×844, 844×390, 768×1024 and 1280×720 profiles. At each profile assert all eight dial directions are visible, independently reachable and dispatch only their intended command; assert horizontal carousel scrolling does not pan the map, alter a movement preview or activate an entry, while direct entry taps still work. Capture representative screens, browser console/network errors, engine/export and deployed SHA, state checkpoint IDs/hashes, and assert interaction semantics as well as bounds/hit targets. Screenshot comparison is supplementary evidence, not a substitute for state assertions. Label all results browser emulation. Physical-device and subjective playtesting remain optional in #227.

## 14. Independent reviews and resolved findings

Reviewers were separately tasked to inspect current source, issue evidence and this design. Record final reviewed commit and summary here before the documentation PR is ready:

| Review | Findings and severity | Resolution |
| --- | --- | --- |
| Architecture | Avoid repeating completed v0.8 contracts; troop rings must represent shared movement; footprint issue is unproven; turn idempotency requires a demonstrated race; audit event payload before engine gap. | Incorporated in §10: conditional engine gap table, shared movement display, visual diagnosis before engine changes, and UI latch before unproven idempotency work. Final delta review found no remaining architecture or dependency blocker. |
| Presentation / UX | Agent 1.1 found no material blocker; requested a per-profile assertion for all eight dial directions and carousel-scroll isolation from map input. | Added explicit per-profile visibility, reachability, command-target and gesture-isolation assertions in §§2.3 and 13.3. No browser result is claimed by this design review. |
| QA | Independent QA reviewer found no other material gap and confirmed that §§24–31 remain preserved; full v0.9 browser coverage is correctly identified as future work. | Added the §§24–31 compatibility crosswalk in §9.1 and explicit dial/carousel checks to the browser acceptance plan. Final delta review found no QA blocker. |
| Backlog | Architecture/backlog review found the count was stale and requested explicit graph edges for completed #333 and #291/#199/#336/#340 sequencing. A separate live backlog audit confirmed the corrected issue count, draft PR statuses, ownership and child-tree migration approach. | Recounted 28 open issues including review-only #356; added its disposition and explicit merged-contract/integration edges. Added #221 plus mandatory full-tree inventory before epic supersession. No live ownership/dependency changes are made in this planning PR. Final audit found no backlog mismatch. |
| Engine contract readiness | Agent 2 recommended no new engine work and flagged API-level preview verification for completion. | Rechecked the v0.8 contract documents, source API entry points and focused headless runner on the latest-main baseline (§10). No new engine operation or implementation issue is proposed; #356 remains the separately assigned evidence handoff. |

Review verdict: architecture, presentation/UX, QA and backlog reviews found no remaining material blocker. Source and focused headless evidence show that the v0.8 engine contracts required for presentation are available; no v0.9 engine addition is justified. Issue #356 remains active on GitHub for Agent 2's formal handoff. Backlog migration and all production implementation remain approval-gated.

## 15. Recommended implementation order and token-efficient plan

1. After approval, migrate issue descriptions/epics and dependencies in one reviewed planning pass; do not start implementation until approved baseline and ownership are explicit.
2. Agent 1 completes #291 shared map overlay foundation on current reusable shell, then integrates #199 map-first entry, top bar and persistent dial. Reuse current map, camera, selection, routes and dial; no engine refactor.
3. Agent 1 builds the roster carousel and contextual army/troop strip against existing #330 contracts. In parallel, Agent 1.1 can implement report component and deterministic interaction specifications against immutable battle fixtures without editing shared map shell.
4. Agent 1 integrates #293/#336/#294 settlement interface and transfer quantity confirmation against #333 previews. Preserve PR #340 reusable components; revise only shared interfaces after coordination.
5. Resolve only proven C blockers; likely items to check are production event detail, battle event retention and turn-transition reentrancy. Keep engine work unstacked where possible.
6. Agent 1.1 extends #296 reports, artifact discovery and message history; Agent 1 integrates modal routing and selection return. Implement mandatory new-day acknowledgment once event order and privacy contract are confirmed.
7. Update #189 tutorial after final UI component behaviors stabilize. Add five-day deterministic scenario/checkpoints and expand #237 profiles in #298; do focused tests during slices and full CI/browser matrix at integration boundaries.
8. Merge through independent review, required CI and deployed exact-SHA verification. Reevaluate dependencies after each merge under #239's current manual process.

Existing draft PR #340 remains under its current #336 authorization; this planning task neither edits nor approves its branch, review, merge or deployment. After owner approval of v0.9, coordinate reuse of its components in the settlement slice.

## 16. Owner decisions and risks

No new gameplay decision is needed for this proposed baseline. Owner approval is required for the design and the proposed post-approval backlog migration, as requested. Before implementation resolves the following as documented interaction details or records an issue if engine data proves missing:

- The exact bounded same-destination double-tap interval and drag threshold, calibrated in browser profiles.
- Whether the old “Done” center control in the current dial remains as a separate action or disappears; it is not a movement direction and must not reduce eight-direction availability.
- Exact event ordering for hot-seat turn transition, mandatory new-day acknowledgment and privacy handoff.
- Deployed footprint discrepancy, if reproduced; current source alone does not establish its reported cause.
- Whether current battle event payload snapshots every requested casualty/hero XP/reward field and retained history; no speculative contract issue before audit.

Principal delivery risk is not engine readiness but integration across an existing screen-oriented shell and incomplete end-to-end browser acceptance. Preserve #340 and merged v0.8 contracts, implement map overlays incrementally and test on exact deployed build before making any completion claim.

## 17. Post-approval backlog migration checklist

1. Merge approved TAD docs PR.
2. Update retained issues #185/#187/#189/#199/#200/#232-237/#291/#293/#294/#296/#297/#298/#336 with precise changed acceptance.
3. Create/link four approved epics A-D and mark implementation backlog approved.
4. Reparent unfinished requirements from #225/#287/#329 while keeping comments, evidence, PRs and assignments intact.
5. Update priorities, dependencies and issue links; add only verified contract gaps.
6. Close verified duplicates (#127 only after unique criteria transfer); close completed issues only with completion evidence.
7. Close #225/#287/#329 as superseded, not completed, with replacement epic links and preserved historical scope.
8. Verify active PR #340's issue/epic relation and preserve the current author/assignee.
9. Confirm no active issue depends on a superseded epic incorrectly.
10. Check the resulting dependency graph for cycles and resolve them before claiming work.
11. Confirm agent ownership: Agent 1 A/B integration; Agent 1.1 bounded D and browser slices; Agent 2 only verified engine C.
12. Publish autonomous goals with acceptance, exact dependency/fixture contracts, branch/worktree boundaries and merge/deployment evidence requirements.

No backlog issue is closed or reassigned by this documentation proposal. The post-approval migration is an explicit later action.

## Owner amendment for settlement entrances

[#406](https://github.com/yanis-kr/warlords-of-the-last-crown/issues/406) supersedes
the prior corner-gate and wall-flight provisions. A castle or hamlet occupies a
3 × 2 or 2 × 3 rectangle. Exactly one gate lies inside the footprint at the
center of a long edge, facing north, east, south or west. The other five cells
are impassable, including in flight. The three outward adjacent squares are
the only entry and exit directions. Legal diagonal gate steps bypass generic
corner blocking and still pay their ordinary terrain and diagonal costs.

Movement and attacks selected by settlement target its gate subject to existing
scouting and confirmation rules. An army on the gate is the visitor. Artwork
and visit controls use the authoritative footprint and gate, and the visitor
icon draws over the gate. Meeting, exchange, merging, recruitment, combat and
capture follow existing rules. Generation must validate a reachable approach.
