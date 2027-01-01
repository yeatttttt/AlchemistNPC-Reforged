# Local source-only compile gate

This gate checks a clean checkout at an explicitly supplied Git commit. It compiles every tracked production C# file against local tModLoader and reference assemblies, excluding `tests/`. It does not build a `.tmod`, write a production DLL/PDB, load or execute mod binaries, or start Terraria/Steam.

## Required local inputs

- PowerShell 7 and Git.
- An already installed .NET 10 SDK (the exact SDK version must be supplied; Roslyn is taken from that SDK). Previously verified SDK: `10.0.405`.
- Local tModLoader `2026.10.3.1` (Terraria 1.4.4.9), including `tModLoader.dll`, its `Libraries` directory and `Basic.Reference.Assemblies.Net80.dll` (the .NET 8 reference assembly helper supplied by tML). The trusted .NET 8 reference-assembly helper and Roslyn execute as tooling; the tML and Calamity assemblies are read as metadata only.
- A local, authorized `CalamityMod.dll` reference; the production source directly references it. No optional mod is launched or installed by this gate.

Use the actual paths already present on your machine, for example:

```powershell
pwsh -NoProfile -File ./tests/Compile-Source.ps1 `
    -ExpectedCommit <full-40-character-commit> `
    -DotnetHost <path-to-local-dotnet-host> `
    -SdkVersion 10.0.405 `
    -TmlRoot <local-tModLoader-directory> `
    -Net80ReferenceAssembly <local-Basic.Reference.Assemblies.Net80.dll> `
    -CalamityReference <local-CalamityMod.dll>
```

The script selects the requested SDK without roll-forward and creates a uniquely named temporary directory; it copies only its own probe sources there. Restore uses an explicit empty-source NuGet configuration and existing local framework packs/references, with NuGet/CLI caches redirected to scratch. No package dependency or network restore is needed. A compiler failure, wrong commit, dirty checkout or missing input is a failure, not a skipped gate. Scratch and build outputs for the probe itself are removed on exit; production output stays in memory.

Expected baseline: `729` tracked production C# files, `75` tML/Calamity metadata references and `163` .NET 8 references for the previously tested local installation. Existing warning classes can be reported; a successful emit indicates source compilation only. Counts may change as deliberate source or pinned reference changes are reviewed.

For the remaining local regression scripts, run every tracked `tests/Test-*.ps1` in its own PowerShell process and treat nonzero exit as a failure. This source gate does not replace those tests, a native `.tmod` package content audit, isolated native gameplay smoke, optional dependency/multiplayer testing, or release permission review.
