# Presentation

This document defines the game's presentation and identifies future work. [LORE.md](LORE.md) is authoritative for mythology; the [TAD](TAD.md) governs gameplay rules. Store player-facing strings so that future localization is possible. Start with static artwork and simple transitions; defer cinematic animation, music, voice narration and advanced effects.

## Main menu

The start screens (title, New Campaign, Settings, How to Play) are specified in [TAD v0.13 §3.1](tad-v13-raven-crown.md). Do not show the full legend automatically on every launch.

## The Legend

Show the [official legend](LORE.md#the-legend) over the main artwork or another appropriate background, with a simple way back to the main menu.

## New campaign introduction

After campaign configuration and before the first playable turn, show this short introduction with **Begin Campaign** and **Skip Introduction** controls:

> The First King is dead. His kingdom is divided, and the power of his Crown lies scattered among ancient relics.
>
> Whoever reunites them will awaken a power no army can withstand.
>
> Conquer your rivals or reclaim the Crown.

No animation, music or voice narration is required.

### Illustrated introduction (planned)

[#898](https://github.com/yanis-kr/warlords-of-the-last-crown/issues/898) replaces the text above with six paintings, once they are made and approved. The story plays before the first campaign started on a device. Later campaigns go straight to the first turn, and The Legend can replay it. Every picture has **Next** and **Skip Introduction**; the last has **Begin Campaign**. Nothing advances on its own.

| # | Scene | Caption |
| --- | --- | --- |
| 1 | The First Kingdom | Long ago, the First King united the rival kingdoms beneath a single Crown. |
| 2 | The fall | When he died, every lord reached for the Crown, and the First Kingdom fell. |
| 3 | The breaking of the Crown | At the Ancient Forge, its guardians broke the Crown, sealed its power in relics and scattered them across the land. |
| 4 | The first relic | Centuries later, a wanderer uncovers a relic, and its light wakes again. |
| 5 | The war for the relics | Rival warlords march. The way to the other relics leads through their armies. |
| 6 | The Crown reforged | It is said that one ruler will reforge the Crown and unite the land. Conquer your rivals or reclaim the Crown. The fate of the kingdom is yours to decide. |

Each painting is one 2:3 portrait that fades into the page color: above the caption on an upright phone, beside it on a wide screen. A short crossfade and a very slow zoom are enough, and Reduce Motion turns both off. Captions are live text, never painted. The image prompts are in [design/story-intro/prompts.md](design/story-intro/prompts.md).

## Military victory

**Victory of Steel**

> Every rival kingdom has fallen. Through courage, strategy and military strength, you have united the land.
>
> You have earned the throne.

## Artifact victory

At the Ancient Forge, selecting a Crown Relic on a hero carrying the full required set offers **Forge the Lost Crown**. Ask for confirmation before showing the ending. On Extra Small the question comes as soon as the player's heroes hold all relics, and Not Now leaves Forge Crown on the map. A yes begins the forging, which takes a day: the map says so, Crown Relics repeats it, and the other kingdoms' day reports open with the warning and the way to each hero who holds a relic (#789).

**Victory of the Crown**

> Across the land, ancient monuments awaken. Forgotten guardians rise, and the power of the First Kingdom returns.
>
> The Last Crown has awakened beneath your banner.
>
> The Age of Warlords is over.

Both victory screens should eventually provide access to campaign statistics and the main menu. Their visuals do not add rules or an additional victory phase.
