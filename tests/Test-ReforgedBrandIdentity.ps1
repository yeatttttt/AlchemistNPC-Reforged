# Static release identity/support contract. No network or game.
$ErrorActionPreference='Stop'
$root=Join-Path $PSScriptRoot '..'
$main=Get-Content -Raw -LiteralPath (Join-Path $root 'AlchemistNPCReforged.cs')
$cal=Get-Content -Raw -LiteralPath (Join-Path $root 'ExternalHelpers/SubMods/CalamityHelper.cs')
$config=Get-Content -Raw -LiteralPath (Join-Path $root 'ModConfig.cs')
if($main -notmatch 'GithubUserName\s*\{\s*get\s*\{\s*return "yeatttttt";' -or $main -notmatch 'GithubProjectName\s*\{\s*get\s*\{\s*return "AlchemistNPC-Reforged";'){throw 'Incorrect project GitHub identity'}
if([regex]::Matches($cal,'Please report this to the Reforged team: https://github\.com/yeatttttt/AlchemistNPC-Reforged/issues').Count -ne 2){throw 'Both compatibility warning paths must point to official issue tracker'}
if($cal -match 'report this to Ferris|\[AlchemistNPCReborn\]' -or [regex]::Matches($cal,'\[AlchemistNPC: Reforged\]').Count -ne 5){throw 'Stale compatibility warning label'}
if($config -notmatch 'You have no rights to change AlchemistNPC: Reforged configuration\.' -or $config -match 'rights to change AlchemistNPCReborn\.modConfiguration'){throw 'Incorrect configuration permission label'}
$cache=Get-Content -Raw -LiteralPath (Join-Path $root 'ExternalHelpers/ExternalModCache.cs')
if($cache -match '\[AlchemistNPCReborn\]' -or [regex]::Matches($cache,'\[AlchemistNPCReforged\]').Count -ne 3){throw 'Stale dependency warning label'}
'PASS: exact own GitHub identity, two official support routes, eight warning tags and configuration permission label'
