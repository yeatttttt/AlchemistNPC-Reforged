# Dimensional Casket dormant native acceptance receipt

Source: `3df4f002d93932d3fa22f3bb19532cbd89c124ec`. These runs were performed in a disposable, isolated single-player Expert profile with a separately built diagnostic-only package; the main item/UI host remains inactive.

## Native Merchant purchase

Package SHA-256: `DEB07A58DB4917DB0109073360EE46E8509CB7478A3D198C3B5B402D1B0E4D80`.

Actual held-item use and Merchant UI click opened the named native Merchant shop at 2653.9 px. Actual hover displayed Torch (type 8, shop slot 6), engine quote 44 copper, balance 1000 copper. One physical left click (no repeat, shift/control, or right-click) acquired one Torch and debited exactly 44 copper, leaving 956 copper. The purchased item was physically placed into an empty hotbar slot. The native cursor/inventory mirror is a clone and was not double-counted. No hardcoded price assertion.

## Native map close and isolation

Package SHA-256: `9FFA1DD6468FC931B5DFAD961820AB97EC0B90EA23F411E47A25C7D896F978FA`.

Actual item use, Merchant button, fullscreen map button and native map return button were clicked. Native map entry: `talk=-1 shop=0 inventory=False`. All 22 focused checks passed: owned lease released, no item or currency mutation, stale selector callbacks cannot operate on its replacement, exact Casket moved to a different slot cannot retain the lease, ordinary same-vendor replacement closes at normal range, and failed opening after a same-vendor native replacement preserves the replacement shop. Final markers: `NATIVE_CASKET_ACTUAL_MAP_CLOSE_PASS`, `NATIVE_CASKET_FAILED_OPEN_PRESERVES_SHOP`, `ACTUAL_CASKET_UI_DONE checks=22`.

Both isolated clients closed normally; ordinary profile config/input/enabled-file hashes and times and Mods-directory modification time matched the pre-run metadata. No multiplayer or Workshop publication, no intentional achievement action, no purchase replay on the map-close run.

Limits: physical Escape was not verified. Other shop routes were not native-tested; this is not full original Casket parity or authorization to activate the prototype. The fixture hooks and input were confined to the disposable test clients.

## Second route: Demolitionist

Original behavior: [legacy callback 3](https://github.com/VVV101/AlchemistNPC/blob/96065b4863d06890ba0a6314688b7ae5de203125/Interface/DimensionalCasketUI.cs#L717-L735) (blob `5879a7b691942ff2ebcf4cfc1cb3ad53da3b0b3a`) opens vanilla shop index 4 when a Demolitionist exists. No extra progression gate or alternative vendor in the callback. [Pinned tModLoader shop database](https://github.com/tModLoader/tModLoader/blob/v2026.10.3.1/patches/tModLoader/Terraria/ModLoader/NPCShopDatabase.cs) (blob `61bf394d73475d5e7d66ebf0942e95b87ef6574d`) registers the default named Demolitionist shop and index 4. The prototype independently resolves that exact NPC type and registered nonempty shop, retains the exact displayed NPC instance/slot and opening item context, and sends only the selected route through the existing guarded native opening transaction. It does not expose a third route or alter prices, eligibility, or the native shop inventory.

Controller fixture: 50 checks, including independent Merchant and Demolitionist selections, absent/late/stale Demolitionist rejection, no cross-route or same-type fallback, and unchanged stale-view guards. Range 193, session 79, route manifest 313 mocked checks, pinned 732-source compile successful. Actual Demolitionist UI, far-range and map-close acceptance are recorded below; the candidate remains dormant.

Native acceptance source `5b340da7612dae8a560eedec85e8b79be2b67a50`, package SHA-256 `2F561110FA514F79E140958FEA6AB3E6EF39456959B42F131E62EC121B739CAD` (733 sources including local diagnostic only; emit succeeded). The real held-item click produced a selector with the unavailable Merchant button gray and the present Demolitionist available. Clicking the Demolitionist button physically acquired the exact native named shop; unconditional expected stock verified and the shop remained owned >1600 pixels from the player for 90 consecutive updates (target initially positioned 2400 pixels away). Native fullscreen map click and return produced `talk=-1 shop=0 inventory=False`; ownership and range hook released, coin and tracked item count unchanged. `ACTUAL_DEMOLITIONIST_UI_DONE checks=103` PASS (90 are tick observations, not separate test cases). The disposable client closed normally; ordinary profile config/input/enabled-file hashes and times and Mods-directory modification time matched pre-run metadata.

No Demolitionist purchase or physical Escape was attempted. Stale/replacement/slot guards are verified by the updated mocked controller and prior separate actual Merchant test, not independently re-exercised in this second-route native run. No production activation, multiplayer or Workshop publication.

## Four additional dormant vanilla routes

The same original UI blob `5879a7b691942ff2ebcf4cfc1cb3ad53da3b0b3a` at legacy commit `96065b4863d06890ba0a6314688b7ae5de203125` and the same pinned modern `NPCShopDatabase` blob `61bf394d73475d5e7d66ebf0942e95b87ef6574d` verify the following exact ordinary vendor mappings. Each legacy callback checks existence of the corresponding NPC and opens that exact vanilla shop index; no extra progress condition in these callbacks. Modern registration uses the native default `Shop` and preserves native individual stock conditions; no stock or price logic copied or changed.

| Callback | Legacy NPC | Legacy vanilla index | Native named shop | Legacy callback source |
|---|---|---:|---|---|
| 1 | ArmsDealer | 2 | Terraria/ArmsDealer/Shop | [677](https://github.com/VVV101/AlchemistNPC/blob/96065b4863d06890ba0a6314688b7ae5de203125/Interface/DimensionalCasketUI.cs#L677) |
| 4 | Dryad | 3 | Terraria/Dryad/Shop | [737](https://github.com/VVV101/AlchemistNPC/blob/96065b4863d06890ba0a6314688b7ae5de203125/Interface/DimensionalCasketUI.cs#L737) |
| 8 | Mechanic | 8 | Terraria/Mechanic/Shop | [836](https://github.com/VVV101/AlchemistNPC/blob/96065b4863d06890ba0a6314688b7ae5de203125/Interface/DimensionalCasketUI.cs#L836) |
| 10 | Wizard | 7 | Terraria/Wizard/Shop | [876](https://github.com/VVV101/AlchemistNPC/blob/96065b4863d06890ba0a6314688b7ae5de203125/Interface/DimensionalCasketUI.cs#L876) |

Only these four plus already native-tested Merchant and Demolitionist are in the fixed fixture allowlist. It must not enumerate all manifest registrations. Each route captures independently displayed immutable NPC identity, slot, type and callback; on explicit click it rechecks the exact NPC, local item identity, world, player, idle state and native registry. A missing or replaced vendor cannot fall back to another target or silently become enabled. Special, modded, unresolved and other vanilla routes remain disabled. Controller 94, range 193, session 79 and manifest 313 mocked checks PASS; pinned compilation of all 732 sources succeeded. Native acceptance of the four additional routes is recorded below. No production activation.

Native acceptance source `4f6748dcf0512abf7233ff035ff05e7e3bd3abe8`, diagnostic package SHA-256 `568CAA65D1CB9B171E390D1DE16A944FAEA20EC6426FA273B862F2ECEAD48C11` (733 sources including local diagnostic only; emit pass). One isolated single-player Expert session completed the four additional routes in sequence. Actual rendered six-route selector at 2560×1392 had two columns, three rows, all labels legible without clipping, and both absent Merchant and Demolitionist buttons gray while the four available routes were enabled. Actual physical held-item use and corresponding button clicks each opened exactly the selected native NPC and registered named shop, with three expected unconditional stock entries and vendor distance >1600 pixels. Native fullscreen map open/return physically closed each shop, yielding `talk=-1 shop=0 inventory=False` and released ownership/hook. Old exact UIState selection and cancellation tokens were rejected on each replacement selector. The Casket, coins and remaining inventory stayed unchanged through all four cycles. `CASKET_BATCH_CLOSE_PASS` recorded ArmsDealer, Dryad, Mechanic and Wizard, final `ACTUAL_VANILLA_BATCH_DONE checks=47` PASS. Normal client exit verified; ordinary profile config/input/enabled-file hashes and times and Mods-directory modification time matched pre-run metadata.

No purchases, physical Escape, gamepad navigation or other DPI/language layouts tested in this batch. No production activation, multiplayer or Workshop publication. Prior Merchant purchase and Demolitionist native tests are separately scoped above.

## Five additional dormant vanilla routes

The original callbacks below in the same pinned legacy UI blob each check that the corresponding NPC exists and select its exact vanilla index. The pinned modern shop database confirms their exact default `Shop` registrations. Painter's separately registered `Decor` route is deliberately excluded: callback 5 maps only index 15, not the modern separate Decor shop. No alternative shop, special action, custom currency or stock gate is changed.

| Callback | Legacy NPC | Legacy vanilla index | Native named shop | Legacy callback source |
|---|---|---:|---|---|
| 5 | Painter | 15 | Terraria/Painter/Shop | [757](https://github.com/VVV101/AlchemistNPC/blob/96065b4863d06890ba0a6314688b7ae5de203125/Interface/DimensionalCasketUI.cs#L757) |
| 6 | DyeTrader | 12 | Terraria/DyeTrader/Shop | [777](https://github.com/VVV101/AlchemistNPC/blob/96065b4863d06890ba0a6314688b7ae5de203125/Interface/DimensionalCasketUI.cs#L777) |
| 9 | Steampunker | 11 | Terraria/Steampunker/Shop | [856](https://github.com/VVV101/AlchemistNPC/blob/96065b4863d06890ba0a6314688b7ae5de203125/Interface/DimensionalCasketUI.cs#L856) |
| 11 | WitchDoctor | 16 | Terraria/WitchDoctor/Shop | [896](https://github.com/VVV101/AlchemistNPC/blob/96065b4863d06890ba0a6314688b7ae5de203125/Interface/DimensionalCasketUI.cs#L896) |
| 12 | Cyborg | 14 | Terraria/Cyborg/Shop | [916](https://github.com/VVV101/AlchemistNPC/blob/96065b4863d06890ba0a6314688b7ae5de203125/Interface/DimensionalCasketUI.cs#L916) |

Fixed allowlist now covers eleven routes; the other 39 legacy callbacks remain disabled. The two-column fixture grid derives height from six rows (570×415 logical panel), has centered final odd button and separate status/close rows. Mocked logical geometry verifies button bounds, no overlaps and conservative fit in 800×720 logical space, not actual visual/DPI proof. Controller 156, range 193, session 79, manifest 313 mocked checks PASS; pinned 732-source compile successful. Actual five-shop and new layout native acceptance recorded below. No production activation.

Native acceptance source `f59760a25a8a8fb287a4b2fa917e7ec33e987540`, diagnostic package SHA-256 `6877CB02D4DDF6ACE56B69CF0E615EB2436629ED2208476E565DE898629EC70D` (733 sources including local diagnostic only; emit pass). One isolated single-player Expert session completed the five routes in sequence. Actual rendered eleven-route selector at 2560×1392 had six rows and a centered final Cyborg button; all labels/status/Close legible without clipping, six unavailable vendor buttons gray and five present vendors enabled. Each physical held-item/menu click opened the exact selected native NPC and registered default named shop with expected unconditional stock and vendor distance >1600 pixels. Painter included painting tools and excluded the representative Decor wallpaper, confirming the default Shop rather than Decor. Cyborg's unconditional stock was deliberately checked without forcing progression. All five physical map open/return cycles closed the shop (`talk=-1 shop=0 inventory=False`) and released the lease/hook. Old exact UIState tokens could neither select nor cancel their replacement. Casket identity, coins and remainder of inventory stayed unchanged. Final `ACTUAL_VANILLA_BATCH_DONE checks=60` PASS, five `CASKET_BATCH_CLOSE_PASS` markers. Normal client exit verified; ordinary profile config/input/enabled-file hashes and times and Mods-directory modification time matched pre-run metadata.

No purchases, physical Escape, gamepad navigation, or other DPI/language layouts tested in this batch. No production activation, multiplayer or Workshop publication. Eleven standard vanilla routes have separately scoped native open/close acceptance; remaining legacy routes are not implied to work.

## Final six ordinary vanilla routes

All remaining ordinary vanilla shop callbacks are direct NPC-existence checks and exact vanilla shop index selections in the pinned legacy UI blob; their default modern registrations are confirmed in the same pinned `NPCShopDatabase`. Goblin Tinkerer shop is not reforge (7R) and Stylist shop is not hairstyling (16R). The latter two special actions remain explicitly unsupported; neither is a named ordinary shop. No Nurse shop callback exists in the original; no added vendor or fallback.

| Callback | Legacy NPC | Legacy vanilla index | Native named shop | Legacy callback source |
|---|---|---:|---|---|
| 7 | GoblinTinkerer | 6 | Terraria/GoblinTinkerer/Shop | [797](https://github.com/VVV101/AlchemistNPC/blob/96065b4863d06890ba0a6314688b7ae5de203125/Interface/DimensionalCasketUI.cs#L797) |
| 13 | Pirate | 17 | Terraria/Pirate/Shop | [936](https://github.com/VVV101/AlchemistNPC/blob/96065b4863d06890ba0a6314688b7ae5de203125/Interface/DimensionalCasketUI.cs#L936) |
| 14 | Clothier | 5 | Terraria/Clothier/Shop | [956](https://github.com/VVV101/AlchemistNPC/blob/96065b4863d06890ba0a6314688b7ae5de203125/Interface/DimensionalCasketUI.cs#L956) |
| 15 | Truffle | 10 | Terraria/Truffle/Shop | [976](https://github.com/VVV101/AlchemistNPC/blob/96065b4863d06890ba0a6314688b7ae5de203125/Interface/DimensionalCasketUI.cs#L976) |
| 16 | Stylist | 18 | Terraria/Stylist/Shop | [996](https://github.com/VVV101/AlchemistNPC/blob/96065b4863d06890ba0a6314688b7ae5de203125/Interface/DimensionalCasketUI.cs#L996) |
| 17 | PartyGirl | 13 | Terraria/PartyGirl/Shop | [1035](https://github.com/VVV101/AlchemistNPC/blob/96065b4863d06890ba0a6314688b7ae5de203125/Interface/DimensionalCasketUI.cs#L1035) |

Fixed allowlist now covers all 17 ordinary original vanilla shops; 33 other legacy callbacks (2 special, 31 mod) remain unimplemented in the fixture. The same guard refuses absent/empty/invalid registered shops, stale exact NPC/slot/selection, and no broad fallback. Fixed two-column layout expands to 9 rows (570×553 logical), centered final odd button, separate status/Close; mocked geometry confirms conservative 800×720 logical bounds and no button overlaps. No paging needed at that logical size; actual smaller-window / DPI behavior still requires visual proof. Controller 222, range 193, session 79, manifest 313 mocked checks PASS; pinned build of 732 sources succeeded. The six added routes receive native acceptance below; the 17-route selector remains dormant.


Native acceptance source `5cfa2722a963516d771135399738ef16e7ba774b`, diagnostic package SHA-256 `42124FE853C37BBBD258C6F77989772737CEAB65EA177F6D6B0A2FD7FCF07135` (733 sources including local diagnostic only; emit pass). One isolated single-player Expert session completed the six routes in sequence. Actual rendered seventeen-route selector had nine rows at 2560×1392 window size (engine client 2560×1369); all seventeen vendor labels, status and Close were legible and unclipped, eleven absent vendors gray and six present vendors enabled, final Party Girl button centered. Physical held-item and selector clicks each opened the exact named native shop, vendor distance >1600 pixels, and confirmed three unconditional pinned stock markers:

- Goblin Tinkerer: Rocket Boots, Ruler, Tinkerer's Workshop.
- Pirate: Cannon, Cannonball, Pirate Hat.
- Clothier: Black Thread, Pink Thread, Familiar Wig.
- Truffle: Mushroom Cap, Strange Glowing Mushroom, My Son.
- Stylist: Hair Dye Remover, Depth Hair Dye, Wilson Beard Short.
- Party Girl: Beach Ball, Confetti Gun, Smoke Bomb.

No world progression forced to expose gated stock. Each of six physical map open/return cycles closed native shop (`talk=-1 shop=0 inventory=False`) and released owned lease/hook. Exact stale UIState tokens could neither select nor cancel their replacement. Exact Casket instance, coins and remainder of inventory unchanged. Final `ACTUAL_VANILLA_BATCH_DONE checks=71` PASS, six `CASKET_BATCH_CLOSE_PASS` markers. Disposable inventory/state restored, normal client exit verified; ordinary profile config/input/enabled-file hashes and times and Mods-directory modification time matched pre-run metadata.

All seventeen ordinary original vanilla shops now have separately scoped native open/close evidence; only Merchant has the prior actual purchase/debit evidence. This final batch did not purchase, test physical Escape, gamepad navigation or other DPI/language layouts. The two special vanilla callbacks and thirty-one mod callback routes remain unsupported by the dormant fixture. No production activation, multiplayer or Workshop publication.

## Architect Torch (first own-mod named shop, native pending)

Original callback 205 ([legacy CasketUI](https://github.com/VVV101/AlchemistNPC/blob/96065b4863d06890ba0a6314688b7ae5de203125/Interface/DimensionalCasketUI.cs#L1290)) requires an existing Architect and chooses its fifth shop. The legacy shop lists Torch at 50 copper; current authorized Architect source registers `NPCShop(Type, Torch)` with Torch 50, Tiki Torch 250 and remaining stock unchanged. No optional NPC or different Architect category is enabled.

The dormant selector extends its explicit allowlist to 18 routes (same nine-row logical panel), adding a distinct localized Architect Torches label. Admission freezes the exact NPC, its exact Architect ModNPC instance and back-reference, the registered own internal mod identity/reference/name and the exact native registered `AlchemistNPCRebornAgain/Architect/Torch` shop object/name/type with nonempty entries. It rechecks that identity through the existing guarded opening, owned range and cancellation contexts. Same numeric type, impostor ModNPC, changed instance/mod/back-reference/shop identity/name/type/entries, stale item/world and all adjacent unresolved routes fail closed. No general mod shop support or alternate registration fallback. No price, stock or original progression change.

Production-extracted controller and session fixtures PASS (mocked UI/native calls), existing range and manifest regressions PASS. Pinned 732-source compile successful. Actual native own-mod shop identity, stock, price, selection, range and close remain pending. No production activation, multiplayer or publication.