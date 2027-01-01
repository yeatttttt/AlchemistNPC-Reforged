# Synthetic world tile-stream proof (not a migration tool)

This test is based on the shared bounded gzip/TagIO codec in
`tests/PlayerCopyMigration/Migration.cs.txt` from the player-copy preview.
It does not duplicate that parser, implement a world writer, read a `.wld` or
`.twld`, or accept a file path or caller-supplied saved world. Run
`pwsh -NoProfile -File tests/Test-WorldSyntheticProof.ps1`.

The fixture constructs both old-ID and new-ID records in memory from invented
fixture-only content names. It verifies the pinned tModLoader 2026.10.3.1
`TileIO_Basic`, `ModBlockEntry`, `TileEntry`, `WallEntry`, `TagSerializer`, and
`TagSerializable` behavior: a saved ushort map index represented by the bits
of a big-endian signed TagIO short, `<type>` tag metadata, x-major/y-minor
little-endian binary streams (zero means no extra payload), nonzero tile
color and conditional signed frame coordinates, and nonzero wall color.
The saved IDs, maps, list ordering and all binary payloads must be identical
apart from the explicitly typed owner name. The fixture distinguishes a known
high unsigned ID from a signed read, requires unique/referenced nonzero map
IDs, exact bounds/EOF, and valid generated town room coordinates. It does not
establish that those invented names, fallback fields, or placeholder values
are real game content; no native registry or game is loaded.

The test refuses unknown or mixed owner/entry identities, map and room
collisions, malformed tags, impossible dimensions/coordinates, missing map
references, unreferenced entries, stream truncation/trailing data, and changed
frame/color bytes. The entire world header, chests, NPCs, bestiary, arbitrary
ModSystem data, altered vanilla fields, angler data, nonempty tile entities
and container payloads are **outside this proof** and are rejected rather than
interpreted. Real `.wld` dimensions and companion identity are not parsed or
verified, so no real world can qualify for conversion. An independently
verified paired `.wld` identity/format, all supported native records, exact
old/new registry maps, and isolated native save/load proof would be separate
requirements before reconsidering world migration. Do not copy real saves or
use this proof to edit a world. No `.twld` migration support is claimed.

Official pinned sources: [TileIO_Basic](https://github.com/tModLoader/tModLoader/blob/v2026.10.3.1/patches/tModLoader/Terraria/ModLoader/IO/TileIO_Basic.cs),
[ModBlockEntry](https://github.com/tModLoader/tModLoader/blob/v2026.10.3.1/patches/tModLoader/Terraria/ModLoader/IO/ModBlockEntry.cs),
[TileEntry](https://github.com/tModLoader/tModLoader/blob/v2026.10.3.1/patches/tModLoader/Terraria/ModLoader/IO/TileEntry.cs),
[WallEntry](https://github.com/tModLoader/tModLoader/blob/v2026.10.3.1/patches/tModLoader/Terraria/ModLoader/IO/WallEntry.cs),
[TagSerializer](https://github.com/tModLoader/tModLoader/blob/v2026.10.3.1/patches/tModLoader/Terraria/ModLoader/IO/TagSerializer.cs),
[TagSerializable](https://github.com/tModLoader/tModLoader/blob/v2026.10.3.1/patches/tModLoader/Terraria/ModLoader/IO/TagSerializable.cs).
