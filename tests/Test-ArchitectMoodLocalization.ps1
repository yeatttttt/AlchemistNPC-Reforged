# Static source localization contract: Architect mood aliases must resolve without AlchemistNPCLite.
# Verifies exact HJSON blocks and existing target text, not live NPC localization.
$ErrorActionPreference='Stop'
$root=Join-Path $PSScriptRoot '..'
$en=Get-Content -Raw -Encoding UTF8 -LiteralPath (Join-Path $root 'Localization/en-US.hjson')
$ru=Get-Content -Raw -Encoding UTF8 -LiteralPath (Join-Path $root 'Localization/ru-RU.hjson')
$npc=Get-Content -Raw -Encoding UTF8 -LiteralPath (Join-Path $root 'NPCs/Architect.cs')
$mod=[regex]::Match($en,'(?m)^\t([A-Za-z0-9_]+): \{\r?$').Groups[1].Value
if(!$mod){throw 'Missing mod localization root'}
function GetBlock([string]$text,[string]$indent,[string]$name){
 $rx='(?ms)^'+$indent+[regex]::Escape($name)+': \{\r?\n(.*?)^'+$indent+'\}\r?$'
 $matches=[regex]::Matches($text,$rx)
 if($matches.Count -ne 1){throw "Missing or duplicate block $name"}
 return $matches[0].Groups[1].Value
}
$source=GetBlock (GetBlock $en '\t{2}' 'TownNPCMood') '\t{3}' 'Architect'
$native=GetBlock (GetBlock (GetBlock $en '\t{2}' 'NPCs') '\t{3}' 'Architect') '\t{4}' 'TownNPCMood'
$keys=@('Content','NoHome','FarFromHome','LoveSpace','DislikeCrowded','HateCrowded','LoveBiome','LikeBiome','DislikeBiome','LoveNPC','LikeNPC','DislikeNPC','LikeNPC_Princess')
$sourceKeys=@{}
foreach($m in [regex]::Matches($source,'(?m)^\t{4}(\w+): (.+)\r?$')){
 if($sourceKeys.ContainsKey($m.Groups[1].Value)){throw 'Duplicate source key'}
 $sourceKeys[$m.Groups[1].Value]=$m.Groups[2].Value.Trim()
}
$aliases=@{}
foreach($m in [regex]::Matches($native,'(?m)^\t{5}(\w+): "\{\$([^}]+)\}"\r?$')){
 if($aliases.ContainsKey($m.Groups[1].Value)){throw 'Duplicate native alias'}
 $aliases[$m.Groups[1].Value]=$m.Groups[2].Value
}
if($aliases.Count -ne $keys.Count){throw 'Native alias count changed'}
if($native -notmatch '(?m)^\t{5}Princess_LovesNPC: I like \{NPCName\}\.\r?$'){throw 'Unrelated Princess line changed'}
if($npc -notmatch 'numTownNPCs >= 3 && AlchemistNPCRebornAgain\.modConfiguration\.ArchitectSpawn' -or $npc -notmatch 'NPC\.Happiness\.SetBiomeAffection' -or $npc -notmatch 'NPC\.Happiness\.SetNPCAffection'){throw 'Architect reachable native happiness contract changed'}
if($ru -match '(?m)^\s*TownNPCMood:'){throw 'RU now defines mood keys; extend fallback contract'}
foreach($key in $keys){
 if(!$sourceKeys.ContainsKey($key) -or [string]::IsNullOrWhiteSpace($sourceKeys[$key]) -or $sourceKeys[$key].Contains('{$')){throw "Missing own literal $key"}
 $expected="Mods.$mod.TownNPCMood.Architect.$key"
 if($aliases[$key] -cne $expected){throw "Unresolved standalone alias $key : $($aliases[$key])"}
 if($key -match 'NPC' -and $sourceKeys[$key] -notmatch '\{NPCName\}'){throw "Missing NPCName placeholder $key"}
}
'PASS: 13 Architect native mood aliases reference existing own EN literals; no RU mood override, NPC placeholder preserved.'