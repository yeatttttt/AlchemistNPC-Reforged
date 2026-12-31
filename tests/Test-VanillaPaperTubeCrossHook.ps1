# Cross-hook contract: vanilla Paper Tube drops are registered exactly once, never also spawned by OnKill.
$ErrorActionPreference='Stop'
$source=Get-Content -Raw -LiteralPath (Join-Path $PSScriptRoot '../NPCs/ModGlobalNPC.cs')
$killStart=$source.IndexOf('public override void OnKill(NPC npc)')
$killEnd=$source.IndexOf('private sealed class TinkererEnabledCondition', $killStart)
if($killStart -lt 0 -or $killEnd -le $killStart){throw 'OnKill boundary missing'}
$kill=$source.Substring($killStart,$killEnd-$killStart)
$checks=0
function Check([bool]$ok,[string]$message){if(-not $ok){throw $message};$script:checks++}
Check ($kill -notmatch '\bPaperTube[23]?\b') 'Paper Tube direct OnKill/cross-hook reference could duplicate registered loot'
Check ($kill -match '(?s)if\s*\(npc\.type\s*==\s*NPCID\.MoonLordCore\).*?if\s*\(NPC\.downedMoonlord\s*&&\s*Main\.bloodMoon\).*?Mod\.FindItem\("TheSecretVR"\)\.Type,\s*1\)') 'SecretVR conditional reward must remain'
Check ([regex]::Matches($source,'case\s+NPCID\.MoonLordCore:\s*AddVanillaPaperTubeDrop\(loot,\s*tier3,\s*3\);\s*break;').Count -eq 1) 'Exactly one Moon Lord x3 registry entry'
Check ([regex]::Matches($source,'RegisterVanillaPaperTubes\(npc\.type,\s*npcLoot\);').Count -eq 1) 'Exactly one loot registration call'
Check ($source -match 'ItemDropRule\.NotScalingWithLuck\(item,\s*1,\s*count,\s*count\)') 'Guaranteed quantity, not probability denominator'
Check ($source -match 'modConfiguration\?\.TinkererSpawn\s*==\s*true') 'Current live TinkererSpawn gate'
Write-Output "VANILLA_PAPER_TUBE_CROSS_HOOK_PASS checks=$checks"
