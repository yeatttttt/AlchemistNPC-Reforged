# AlchemistNPC: Reforged

**Restoring the original AlchemistNPC experience for Terraria and tModLoader 1.4.4.**

Reforged is a work-in-progress restoration of the full AlchemistNPC mod. The goal is to bring back its original progression, NPC shops, quests, items and rewards while correcting porting regressions and retaining the gameplay that made the original special.

> **Development status:** Work in progress. This repository is not a release announcement. There is no verified public build, download, or release date for Reforged yet.

## What we are restoring

- **Progression:** boss rewards, Paper Tubes, Torn Notes, blueprints and NPC research.
- **NPC shops:** original item availability, unlock conditions, and Reversivity Coin or gold prices.
- **Items and recipes:** original crafting requirements, accessory effects and weapon behavior.
- **Compatibility:** updating behavior for tModLoader 1.4.4 while preserving the original experience whenever possible.

## Development progress

The [first restoration pull request](https://github.com/yeatttttt/AlchemistNPC-Reforged/pull/1) has merged 62 development commits into the main branch. This is a source milestone, not a released build. Examples include:

| Area | Work merged into the main branch |
| --- | --- |
| Loot and progression | Restored original vanilla Paper Tube and Reversivity Coin reward rules; restored the National Ugandan Treasure drop from Moon Lord under its original equipment condition. |
| Operator | Restored original currency choices, prices, and progression conditions for 51 candidate boss bag offers (15 vanilla, 25 Calamity, and 11 Thorium). Optional item identities have been checked against metadata; actual optional-mod gameplay remains unverified. |
| Recipes | Corrected the tier-three Charm recipe and restored the Life Elixir's reusable stone catalyst behavior. |
| Brewer and Moon Lord booster | Restored the original five-fishing-quest potion shop unlock, combat potion conditions, and incoming-hit mitigation rules. |
| Further original behavior | Corrected the Stopwatch recipe, Jeweler life-upgrade progression, and selected buff and accessory effects. |

At this source milestone, local checks passed all 35 test scripts and compilation of 729 C# source files. Selected mechanics have also been tested in isolated single-player environments. These checks do not establish full gameplay, multiplayer, or optional-mod compatibility.

**Not yet released:** Reforged has not been published on Steam Workshop. Dimensional Casket access remains inactive in the merged source while its interaction and shop routes are reviewed separately. Before distribution, we still need release-package verification, additional native gameplay checks, and confirmation of rights to inherited assets. The release candidate uses the independent internal mod identity AlchemistNPCReforged. Use a fresh character and world; existing-save migration and coexistence with earlier ports or Lite are not yet verified.

## Community, reports and restoration requests

Join the official [AlchemistNPC: Reforged Discord community](https://discord.gg/GUB3ZaQt6) for project updates and discussion.

We welcome bug reports and restoration requests in [GitHub Issues](https://github.com/yeatttttt/AlchemistNPC-Reforged/issues). Choose the relevant template. A useful report includes:

1. The affected mod and a link to its official source or Workshop page.
2. The Terraria, tModLoader and mod versions, plus any relevant optional mods.
3. The expected original behavior, actual behavior, and clear reproduction steps.
4. Relevant error text or a cropped screenshot, with personal information removed.

Requests about other mods are evaluated separately for scope, reproducibility, source availability and permission. A request is not a promise of a port or release.

## Credits and source history

Reforged builds on the work of the original **AlchemistNPC team**, including **VVV101**, the **Secretik (SecretYT)** port, and **FerrisCG**'s continuation.

- [AlchemistNPC — original source history](https://github.com/VVV101/AlchemistNPC)
- [AlchemistNPCRebornAgain — continuation](https://github.com/FerrisComplex/AlchemistNPCRebornAgain)

Their work and attribution remain essential to this restoration. The existing source lineage is retained. The Reforged project name does not imply ownership of, endorsement by, or separate distribution rights to the original mod or third-party assets. Public distribution is subject to permission and release review.

**Compatibility note:** the full AlchemistNPC mod and AlchemistNPC Lite were not designed to run together.
