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

The [restoration draft](https://github.com/yeatttttt/AlchemistNPC-Reforged/pull/1) contains 53 development commits at this progress snapshot, with source fixes still under review. Examples include:

| Area | Work completed in the development branch |
| --- | --- |
| Loot and progression | Restored original vanilla Paper Tube and Reversivity Coin reward rules; restored the National Ugandan Treasure drop from Moon Lord under its original equipment condition. |
| Operator | Restored original currency choices, prices, and progression conditions for 51 candidate boss bag offers (15 vanilla, 25 Calamity, and 11 Thorium). Optional item identities have been checked against metadata; actual optional-mod gameplay remains unverified. |
| Recipes | Corrected the tier-three Charm recipe and restored the Life Elixir's reusable stone catalyst behavior. |
| Brewer and Moon Lord booster | Restored the original five-fishing-quest potion shop unlock and incoming-hit mitigation rules. |

Source-level checks and isolated single-player tests have been performed for selected mechanics. That does not establish full gameplay, multiplayer, or optional-mod compatibility. Experimental and unverified routes are not advertised as working.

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
