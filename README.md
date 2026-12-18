# Warlords of the Last Crown

**Warlords of the Last Crown** (WTLC) is a turn-based fantasy strategy game. Its approved working title is pending trademark clearance. Its tagline is “Many kingdoms. One throne.” and its call to adventure is “Conquer your rivals or reclaim the Crown.” Target platforms are iPhone, iPad and desktop; initial multiplayer is planned as local hot-seat. Inspirations include Warlords, Warlords II, King's Bounty and Heroes of Might and Magic.

Phase 0 proves a small turn-based interface and its delivery pipeline; it is not yet the strategy game. The project uses Godot 4.7.2 Standard, GDScript, the Compatibility renderer, a small headless test runner, GitHub Actions, and GitHub Pages. No backend or paid service is required.

## Getting started (Windows)

Install Godot 4.7.2 Standard and matching export templates, Git, and VS Code with Godot Tools. The default scripts use `C:/Tools/Godot/4.7.2/Godot_v4.7.2-stable_win64_console.exe`; set `$env:GODOT_BIN` to your own console executable if different. Open `project.godot` in Godot; open this folder in VS Code. Run from the repository root:

```powershell
./tools/run.ps1
./tools/validate-fast.ps1
./tools/build-web.ps1
```

The build is in `build/web/`. The test runner exits nonzero on assertion failure. CI runs on pull requests, pushes to main, and manually; the validated main build deploys to [GitHub Pages](https://yanis-kr.github.io/warlords-of-the-last-crown/). See [development](docs/development.md), [deployment and device testing](docs/deployment.md), [architecture](docs/architecture.md), and the [provisional roadmap](docs/roadmap.md).

## Project identity and plans

- [Game design (TAD)](docs/TAD.md) — gameplay rules, balance baselines and implementation decisions.
- [Lore and victory terminology](docs/LORE.md) — authoritative mythology.
- [Art direction](docs/ART-DIRECTION.md), [marketing](docs/MARKETING.md), and [presentation](docs/PRESENTATION.md) — intended identity and future screens.
- [Roadmap and local backlog](docs/roadmap.md) — provisional milestones and independent work items.
- [Asset guidance](assets/branding/README.md) — planned artwork and provenance requirements.
