# Provisional roadmap

> **History.** This file governs nothing. The rules of the game are in the [TAD](../TAD.md); [the archive](README.md) says where each section went.

These milestones are not approved gameplay specifications.

0. Environment, infrastructure, CI/CD and POC.
1. Tile-based map and navigation.
2. Factions, units and armies.
3. Movement and terrain rules.
4. Combat.
5. Cities, recruitment, production and economy.
6. Save and load.
7. AI opponent.
8. Mobile usability and visual improvements.
9. Native mobile builds and store publication, subject to owner approval.

## Extra Small campaign

See the [Extra Small hot-seat POC plan](extra-small-poc.md) for implementation milestones, acceptance checks and decisions to resolve before coding each slice.

## Presentation and branding backlog

Local planning items only; ordering follows dependencies, not a commitment to deliver all features. See the [TAD](../archive/tad-v07-consolidated.md#34-preliminary-development-roadmap) for the gameplay prototype milestones and rules. This is historical planning; some screens and artwork have since shipped. Use the engineering epics #225 and #226 for current status.

### 1. Establish game branding and official documentation

- **Objective:** Establish the approved working identity.
- **Scope:** Lore, art direction, marketing, presentation, asset guidance and this backlog; reconcile the TAD with the game identity.
- **Acceptance criteria:** Documents agree on identity and victory terminology; lore is authoritative; TAD changes preserve rules and record the identity revision in the TAD history.
- **Dependencies:** Owner-provided TAD v0.3 and the approved game identity.
- **Deferred:** New gameplay systems and production artwork.
- **Status:** Foundation documented and reconciled in [TAD v0.4](tad-v07-consolidated.md).

### 2. Generate original main menu artwork

- **Objective:** Create a reusable landscape for the menu and introduction.
- **Scope:** Original art following [art direction](../ART-DIRECTION.md), with provenance and compressed mobile variants.
- **Acceptance criteria:** Landscape supports intended devices and readable UI; contains no embedded text or controls; rights and source recorded.
- **Dependencies:** Item 1 and independent engineering review of art.
- **Deferred:** Animation and cinematic effects.

### 3. Generate game logo and application icon

- **Objective:** Establish recognizable branding.
- **Scope:** Original wordmark and crown icon with provenance and appropriate variants.
- **Acceptance criteria:** Transparent logo, text-free icon legible at small sizes, rights recorded, and assets independently reviewed.
- **Dependencies:** Item 1 and independent engineering review.
- **Deferred:** Store submission and commercial clearance.

### 4. Implement main menu

- **Objective:** Provide the planned entry screen.
- **Scope:** Controls in [presentation](../PRESENTATION.md), separately rendered title and version, and compatible-save gating for Continue.
- **Acceptance criteria:** Controls navigate appropriately; Continue is enabled only for a compatible save; layout works on target screens; behavior is tested.
- **Dependencies:** Item 1, menu art from item 2, and compatible save support for Continue.
- **Deferred:** Cinematics, audio and unsupported navigation flows.

### 5. Implement The Legend screen

- **Objective:** Make the official legend accessible on demand.
- **Scope:** Localizable legend text, suitable background and return navigation.
- **Acceptance criteria:** Text matches [LORE.md](../LORE.md#the-legend); user can return; display is readable on target screens.
- **Dependencies:** Items 1 and 4; independently reviewed art for final presentation.
- **Deferred:** Voice, music and animation.

### 6. Implement skippable campaign introduction

- **Objective:** Present the short introduction before a campaign begins.
- **Scope:** Localizable text and Begin Campaign / Skip Introduction controls after configuration and before the first turn.
- **Acceptance criteria:** Both controls lead to the first playable turn without adding rules; text matches [presentation](../PRESENTATION.md#new-campaign-introduction).
- **Dependencies:** Items 1 and 4; campaign configuration and playable campaign flow.
- **Deferred:** Voice, music and animation.
- **Follow-up:** Six story paintings with captions replace the text ([#898](https://github.com/yanis-kr/warlords-of-the-last-crown/issues/898)).

### 7. Implement military victory presentation

- **Objective:** Present Victory of Steel.
- **Scope:** Text, victory screen and eventual statistics and main-menu navigation.
- **Acceptance criteria:** Correct victory triggers the screen once, text matches [presentation](../PRESENTATION.md#military-victory), and available navigation works; rules remain in the game layer.
- **Dependencies:** Approved TAD and implemented military victory; item 9 for final artwork; statistics support for statistics navigation.
- **Deferred:** Additional combat rules and cinematics.

### 8. Implement Crown victory presentation

- **Objective:** Present Victory of the Crown without adding another gameplay phase.
- **Scope:** Awakening narrative, victory screen and eventual statistics and main-menu navigation.
- **Acceptance criteria:** Approved artifact victory triggers the screen once, text matches [presentation](../PRESENTATION.md#artifact-victory), and available navigation works; rules remain in the game layer.
- **Dependencies:** Approved TAD and implemented artifact victory; item 9 for final artwork; statistics support for statistics navigation.
- **Deferred:** Additional quests, coronation and combat mechanics.

### 9. Generate victory artwork

- **Objective:** Create distinct original art for both victory paths.
- **Scope:** Two compressed, reusable landscape images with recorded provenance.
- **Acceptance criteria:** Both match [art direction](../ART-DIRECTION.md#icon-and-victory-art), leave room for separate UI and have documented rights.
- **Dependencies:** Item 1 and independent engineering review.
- **Deferred:** Animation and effects.

### 10. Prepare App Store metadata and gameplay screenshots

- **Objective:** Prepare truthful publication materials when the game is ready.
- **Scope:** Review [marketing](../MARKETING.md), current store requirements and screenshots of actual gameplay.
- **Acceptance criteria:** Claims and screenshots match the shipping build; metadata and rights are reviewed; no store publication occurs automatically.
- **Dependencies:** Playable release candidate, item 3, trademark review in item 11 and owner approval.
- **Deferred:** Store submission, paid memberships and promotional campaigns.

### 11. Verify game name and trademark availability

- **Objective:** Assess the title before commercial publication.
- **Scope:** Owner-led or qualified professional review of relevant names, territories and classes.
- **Acceptance criteria:** Findings and unresolved risks are documented and the owner makes a publication decision.
- **Dependencies:** Target markets and commercial publication plans identified.
- **Deferred:** Registration, legal guarantees and publication without owner approval.
