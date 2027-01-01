# Synthetic-only shared TagIO fixture. No parameters or world/save access.
$ErrorActionPreference='Stop'
$parser=Get-Content -Raw -LiteralPath (Join-Path $PSScriptRoot 'PlayerCopyMigration/Migration.cs.txt')
$proof=Get-Content -Raw -LiteralPath (Join-Path $PSScriptRoot 'WorldSyntheticProof/Proof.cs.txt')
Add-Type -TypeDefinition ($parser+"`n"+$proof) -Language CSharp
$n=[ReforgedMigration.WorldSyntheticProof.Proof]::Run()
Write-Output "WORLD_SYNTHETIC_PROOF_PASS groups=$n (generated data only; no WLD/TWLD converter)"
