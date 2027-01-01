# Experimental offline player-copy migration

**Not a release migration guarantee. Start a new world and character until
native migration has been independently validated. This preview does not
write real migrated player files and does not convert worlds.** It is release
QA tooling, not distributed inside the mod package.

The old identifier is AlchemistNPCRebornAgain; the target is
AlchemistNPCReforged. The rename must preserve the simple registered
content names and existing mod-owned serialized field names. The old
identifier is rewritten only in explicitly typed tModLoader locations;
arbitrary strings, opaque payloads and numeric IDs are never globally
substituted.

## Evidence and format

Pinned tModLoader source tag v2026.10.3.1:
* IO/TagIO.cs blob 79dfd51aa5b8610f8184df86c8a68c4c2e845565:
  gzip, big-endian named compound, payload IDs 1–11 and ordered lists.
* IO/PlayerIO.cs blob 9fe86cefc9e5f7659f9a5076ecaf57dc1fe417fc:
  SaveData, SaveInventory, SaveResearch, SaveModData, SaveModBuffs,
  SaveUsedMods, SaveLoadouts. This sidecar has no embedded source version
  that authenticates its format; the provided version is an explicit
  provenance declaration, not a discovery of an unknown old version.
* IO/ItemIO.cs blob 88a059c382b65ec20b106d43f5941d87b33d6e75:
  mod/name and Terraria/id identities, item custom data, modPrefixMod/
  modPrefixName, globalData, stack, favourite, slot provided by PlayerIO.
* IO/WorldIO.cs blob cd3a479359341295d876ba4708904d06aa69017e:
  separate .twld world sidecar (see limitations below).

Own source inspected at 430f419: AlchemistNPCRebornPlayer.SaveData
writes only boosts, snatcherC and lifeC; their existing literal keys
and value payloads are preserved. No new recipe identity is synthesized:
PlayerIO has no recipe-name table; research is a typed item identity list.
Recipe group/runtime keys are not save migration fields in this profile.

The pre-rename diagnostic assembly from exact 81b0608 (SHA-256
D0162E3D2BFF4A60559E8538BF4BAFD5CEA921ACD28B3052D19922FE679067BF)
was inspected as PE metadata, not loaded. The old map has 369 nonabstract
ModItem candidates, 91 ModBuff candidates and AlchemistNPCRebornPlayer.
It excludes six conditionally loaded optional content types and the
unverified InvalidPrefix. Type definitions and base classes are not a proof of native registration.
The separately compiled new-ID assembly from exact main 85a002c,
SHA-256 FCA849527F931BE9145F54ED4464036BFC9EDCA56CB79B89900B399F2268C567,
was inspected through the same metadata-only tool: all 461 typed rows
match, normalized map SHA-256
736AEF4445D4CF859FFEFEC056C7AB8B8E19BE8A3012FEB6FC6C7D9BBC3DA9AA.
Actual native registered names and save/load still require verification.
Get-PlayerMigrationContentMap.ps1 reads only a copied local DLL with
explicit identity and SHA and emits map rows, not executable output.
The pinned map is tab-separated kind/name.

## Supported preview profile

A detached pair of same-basename .plr and .tplr copies, with only the old
standalone mod in usedMods. The vanilla companion is copied byte-for-byte;
this does not verify its encrypted identity or matching character.
Supported typed item inventory/banks/armor/dye/loadouts/temporary slots,
research, buffs, own player data and usedMods. Existing vanilla item/buff
IDs and supported scalar fields remain unchanged. Exact slot bounds:
armor 20, dye 10, inventory 59, miscEquips/miscDyes 5 each, bank/bank2/
bank3/bank4 40 each, temporary slots 4, loadouts 0–2 with armor 20 and dye
10. Evidence: pinned Player.cs.patch blob 193a5e033618a9f544d95b5841d051b5954e8ef9
array declarations and bank constructors; Chest.cs.patch
5ca870b98a5db6a48ff01264bdfb61c97e7d6ffc initializes Item[40].
Installed tModLoader.dll SHA-256
A77D5C150323ACB3CF12DD13C5CE2B928EECED9B99768CD59F71A81A68027141
was inspected only as PE/IL metadata: EquipmentLoadout constructor calls
CreateItemArray(20/10) then stores Armor/Dye fields; Player constructor
allocates exactly 3 EquipmentLoadout entries. Slots outside those bounds
or duplicate slots are refused. Unsupported fields,
unknown names, duplicate slots, mixed identities, other mods, modded
prefixes, non-empty custom/global data, unloaded records, modded hair,
modpack/info display/toggle state, malformed or oversized tag data are
refused. It is intentionally conservative, not a universal NBT editor.

Migrate-PlayerCopy.ps1 uses explicit fixed-local scratch path, input copies
in its input subdirectory, expected source and companion hashes, a separately
supplied target-content-map copy and its hash, expected version, and a
create-new output name. It refuses reparse ancestors before reading.
Default is dry-run (PreviewOnly): no output files or directories are created. Each input is read through a held bounded FileStream with exact length, EOF and hash checks; the original copies are rehashed before a successful receipt (not a guarantee against later concurrent changes). Receipt
contains SHA-256 values, identity/version and exact changed field paths only.
An already-new sidecar yields no output and preserves its bytes exactly.

**Preview write gate:** -WriteCopy -SyntheticFixture is permitted only with
the six-byte fictional companion generated by Test-PlayerCopyMigration.ps1;
it is not a valid game player. No real player output is allowed yet.
The synthetic write exercises a same-volume create-new directory rename.
The final directory contains player/ (migrated sidecar and unchanged
companion), backup/ (original exact pair) and migration-receipt.json.
The input pair remains untouched and hashes are checked again before the
atomic rename. Existing destinations are refused. On interruption the
owned temporary directory is retained, not recursively removed. Originals
are the rollback source; the tool never touches a real profile/cloud save.
The fixture test generates all data in scratch, no actual player or world.

## Remaining world migration blockers

.twld is refused, including worlds without an apparent old-mod reference.
The .wld companion must eventually remain paired. WorldIO stores chests
(ItemIO), named ModNPC records, kill counts, bestiary, town manager, angler
quest, ModSystem data, generated-mod provenance and headers. TileIO stores
tileMap/wallMap typed owner/name maps **plus binary tileData/wallData**
whose complete stream framing, saved ushort IDs, frame flags and bounds
must be validated against exact .wld dimensions. Containers have binary
equipment ownership/name tables; tile entities can contain arbitrary
nested item/custom data. Unknown/unloaded records and altered vanilla
fields also need pinned schemas. Do not global-replace mod names or copy
world headers while ignoring these records. Historical generatedWithMods
is provenance, not automatically renamed.

Next: validate real registered names (compiled typed maps already matched)
in a disposable native fixture, migrate a generated .plr/.tplr pair
and verify save/load under the new ID, then adjudicate actual-copy output.
Separate world validation needs pinned TileIO stream/container/entity
coverage and disposable .wld/.twld integration (no real saves or Steam
cloud). Until then there is no promise that an existing character or world
is fully migratable. Export backups and keep the original mod/saves intact.