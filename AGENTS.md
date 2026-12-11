# Development instructions

Work from GitHub issues with clear acceptance criteria; keep changes small and focused. Keep deterministic game state and rules separate from rendering and UI. Test gameplay rules automatically, never bypass failures, and provide implementation and validation evidence in pull requests. Do not claim mobile validation without actual device testing. Maintain web and mobile compatibility. Prefer data-driven definitions for future units, buildings, maps and factions, and reproducible simulations. Avoid unnecessary dependencies and premature optimization. Never publish to commercial stores automatically. Obtain owner approval for paid services and significant architectural changes. See docs/architecture.md and docs/development.md.

Use project documentation as the source of truth: [LORE.md](docs/LORE.md) owns mythology and the [TAD](docs/TAD.md) governs gameplay rules. Reconcile discrepancies with the owner; do not add gameplay systems to support lore. Keep player-facing text organized for future localization, and start with static art and simple transitions. Record provenance and licensing for artwork. The game title is a working title pending trademark clearance.

## Shared issue ownership

GitHub is the coordination record. Run `gh api user --jq .login` before claiming work. `yanis-kr` is Agent 1 (`agent:1`) and `janiskr` is Agent 2 (`agent:2`). Review open issues, assignees, ownership labels, and linked or overlapping PRs before selecting the highest-priority eligible issue.

Every substantive task needs an issue. Before implementation, assign the issue to yourself, add your ownership label and `in-progress`, and remove `agent-ready`. Re-read the issue and confirm its sole agent owner and assignee match your identity. If both agents make a simultaneous initial claim, Agent 1 keeps the claim and Agent 2 removes its own assignment and label. Established ownership can change only after an explicit handover recorded in the issue. Preserve ownership during interruptions and keep the final ownership label when an issue closes.

Record blockers and the condition for resuming in the issue, apply `blocked`, and select other eligible work. Apply `needs-review` when there is evidence or a PR to review. See [the development workflow](docs/development.md#autonomous-development) for status transitions, branches, validation, and handoff notes.
