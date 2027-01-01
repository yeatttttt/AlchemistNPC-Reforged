# Source localization contract: the Alchemist happiness text must resolve without AlchemistNPCLite.
# Validates actual tracked HJSON keys and references, no engine runtime or saves.
$ErrorActionPreference='Stop'
$root=Join-Path $PSScriptRoot '..'
$en=Get-Content -Raw -Encoding UTF8 -LiteralPath (Join-Path $root 'Localization/en-US.hjson')
$ru=Get-Content -Raw -Encoding UTF8 -LiteralPath (Join-Path $root 'Localization/ru-RU.hjson')
$npc=Get-Content -Raw -Encoding UTF8 -LiteralPath (Join-Path $root 'NPCs/Alchemist.cs')
$mod=[regex]::Match($en,'(?m)^\t([A-Za-z0-9_]+): \{\r?$').Groups[1].Value
if(!$mod){throw 'Missing mod localization root'}
$source=[regex]::Match($en,'(?ms)^\t\tTownNPCMood: \{\r?\n\t\t\tAlchemist: \{\r?\n(.*?)^\t\t\t\}')
$native=[regex]::Match($en,'(?ms)^\t\tNPCs: \{.*?^\t\t\tAlchemist: \{\r?\n\t\t\t\tDisplayName: Alchemist\r?\n\s*^\t\t\t\tTownNPCMood: \{\r?\n(.*?)^\t\t\t\t\}')
if(!$source.Success -or !$native.Success){throw 'Missing actual localization block'}
$keys=@('Content','NoHome','FarFromHome','LoveSpace','DislikeCrowded','HateCrowded','LoveBiome','LikeBiome','DislikeBiome','LoveNPC','LikeNPC','DislikeNPC','LikeNPC_Princess')
$sourceKeys=@{}; foreach($m in [regex]::Matches($source.Groups[1].Value,'(?m)^\t{4}(\w+): (.+)\r?$')){if($sourceKeys.ContainsKey($m.Groups[1].Value)){throw 'Duplicate source key'};$sourceKeys[$m.Groups[1].Value]=$m.Groups[2].Value.Trim()}
$actualAliases=@{}; foreach($m in [regex]::Matches($native.Groups[1].Value,'(?m)^\t{5}(\w+): "\{\$([^}]+)\}"\r?$')){if($actualAliases.ContainsKey($m.Groups[1].Value)){throw 'Duplicate native alias'};$actualAliases[$m.Groups[1].Value]=$m.Groups[2].Value}
if($actualAliases.Count -ne $keys.Count){throw 'Native alias count changed'}
if($npc -notmatch 'NPC\.downedBoss1' -or $npc -notmatch 'NPC\.Happiness\.SetBiomeAffection' -or $npc -notmatch 'NPC\.Happiness\.SetNPCAffection'){throw 'Alchemist reachable native happiness contract changed'}
if($ru -match '(?m)^\s*TownNPCMood:'){throw 'RU now defines mood keys; extend this fallback contract'}
foreach($key in $keys){
 if(!$sourceKeys.ContainsKey($key) -or [string]::IsNullOrWhiteSpace($sourceKeys[$key])){throw "Missing own source text $key"}
 $expected="Mods.$mod.TownNPCMood.Alchemist.$key"
 if($actualAliases[$key] -cne $expected){throw "Unresolved standalone alias $key : $($actualAliases[$key])"}
 if($key -match 'NPC' -and $sourceKeys[$key] -notmatch '\{NPCName\}'){throw "Missing NPCName placeholder $key"}
}
'PASS: 13 native Alchemist mood aliases resolve to own EN text; RU falls back to EN, NPC placeholders preserved.'
