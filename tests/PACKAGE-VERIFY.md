# Local diagnostic package verification

This is a read-only verifier for an already-created **diagnostic** tModLoader
package, not a build, install, upload, publish, native game test, signature
validation, or security sandbox. Run on a trusted Windows PowerShell 7
installation with its existing System.Drawing.Common assembly. Nothing is
downloaded. The package and manifest are treated as data, and no package DLL
is loaded.

Inputs must already exist on a fixed local volume, under a dedicated scratch
root. The detached stage must be at runtime/stage/<ModId>, and the package
plus its source manifest must also be contained under scratch; reparse points
are refused. Do not pass an installed game directory, a user save directory,
or a symlinked scratch root. A concurrent hostile same-user process is outside
this check's trust model.

Supply independently established SHA-256 values for the package, pre-stage
manifest, and separately verified own DLL; expected identity, version, loader
version, display name, author, homepage and ordered weakReferences/sortAfter
lists. The manifest is tab-separated without a header:
Git blob SHA-1, file SHA-256, byte length, slash-separated relative path.
It describes precisely the authorized source stage before diagnostic
build.txt adjustments. The stage must contain exactly these paths plus the
own DLL. Only C# source, PNG sprites, HJSON localization, build.txt,
description.txt and Changelog.txt are supported. No audio, QA, IDE files or
other resources are supported. Production root namespaces and root filenames are explicitly allowlisted; hidden, reserved and excluded path components are refused at every depth. New namespaces require deliberate review. The traversal inspects each directory before descending. The internal expected sprite/rawimg conversion
assumes the pinned tModLoader convention (RGBA, transparent RGB normalized,
root icon PNGs retained).

See Get-Help (or the script's parameter block) for required arguments.
Use -ExpectedSources, -ExpectedSprites and -ExpectedLocalization when a
separately approved candidate's exact counts change. -NegativeHeaderChecks
also exercises corruption, truncation, invalid names/bounds and duplicates
in memory. A successful result prints PASS and manifest rows containing only
path, byte count and hash; no source or image bytes are returned.

An Info tag not known to this diagnostic profile is a blocker for review,
not permission to weaken validation. The script intentionally requires
noCompile/includeSource and explicitly checks the relative modSource,
identity and version, credits, description, optional mod lists and absence
of eacPath/private filesystem paths. It does not claim release readiness,
compatibility, rights, or full authenticity based solely on a successful
manifest. No actual diagnostic receipts or assets are tracked here.