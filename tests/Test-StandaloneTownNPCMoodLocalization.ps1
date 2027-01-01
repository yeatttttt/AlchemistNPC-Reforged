# Static source-localization contract: no Terraria startup or translation invention.
$ErrorActionPreference='Stop'
$root=Join-Path $PSScriptRoot '..'
$en=Get-Content -Raw -Encoding UTF8 -LiteralPath (Join-Path $root 'Localization/en-US.hjson')
$ru=Get-Content -Raw -Encoding UTF8 -LiteralPath (Join-Path $root 'Localization/ru-RU.hjson')
$build=Get-Content -Raw -LiteralPath (Join-Path $root 'build.txt')
$mod=[regex]::Match($en,'(?m)^\t([A-Za-z0-9_]+): \{\r?$').Groups[1].Value
if(!$mod){throw 'Missing mod localization root'}
if($build -match '(?m)^\s*(weakReferences|modReferences)\s*=.*\bAlchemistNPCLite\b'){throw 'Lite dependency changed, review standalone contract'}
if($ru -match '(?m)^\s*TownNPCMood:'){throw 'RU now defines mood keys; extend fallback contract'}
$source=[regex]::Match($en,'(?ms)^\t\tTownNPCMood: \{\r?\n(.*?)^\t\t\}')
$native=[regex]::Match($en,'(?ms)^\t\tNPCs: \{\r?\n(.*?)^\t\t\}')
if(!$source.Success -or !$native.Success){throw 'Missing actual localization blocks'}
$keys=@('Content','NoHome','FarFromHome','LoveSpace','DislikeCrowded','HateCrowded','LoveBiome','LikeBiome','DislikeBiome','LoveNPC','LikeNPC','DislikeNPC','LikeNPC_Princess')
$gates=[ordered]@{
 Alchemist='NPC\.downedBoss1'; Architect='numTownNPCs >= 3'; Brewer='NPC\.downedBoss1'; Jeweler='NPC\.downedBoss1'; Musician='NPC\.downedBoss3'; Operator='NPC\.downedBoss2'; Tinkerer='NPC\.downedBoss1'; YoungBrewer='Main\.hardMode'
}
$checks=0;$bad=@()
foreach($npc in $gates.Keys){
 $safeName=[regex]::Escape($npc)
 $target=[regex]::Match($source.Groups[1].Value,('(?ms)^\t{3}'+$safeName+': \{\r?\n(.*?)^\t{3}\}'))
 $actual=[regex]::Match($native.Groups[1].Value,('(?ms)^\t{3}'+$safeName+': \{.*?^\t{4}TownNPCMood: \{\r?\n(.*?)^\t{4}\}'))
 if(!$target.Success -or !$actual.Success){throw "Missing exact $npc mood blocks"}
 $sourceKeys=@{}
 foreach($m in [regex]::Matches($target.Groups[1].Value,'(?ms)^\t{4}(\w+): (.*?)(?=^\t{4}\w+: |\z)')){
   $k=$m.Groups[1].Value
   if($sourceKeys.ContainsKey($k)){throw "Duplicate source $npc.$k"}
   $sourceKeys[$k]=$m.Groups[2].Value.Trim()
 }
 $aliases=@{}
 foreach($m in [regex]::Matches($actual.Groups[1].Value,'(?m)^\t{5}(\w+): "\{\$([^}]+)\}"\r?$')){
   $k=$m.Groups[1].Value
   if($aliases.ContainsKey($k)){throw "Duplicate alias $npc.$k"}
   $aliases[$k]=$m.Groups[2].Value
 }
 if($aliases.Count -ne $keys.Count){throw "$npc native alias count changed"}
 $cs=Get-Content -Raw -LiteralPath (Join-Path $root "NPCs/$npc.cs")
 if($cs -notmatch 'CanTownNPCSpawn' -or $cs -notmatch $gates[$npc] -or $cs -notmatch 'NPC\.Happiness\.SetBiomeAffection' -or $cs -notmatch 'NPC\.Happiness\.SetNPCAffection'){throw "Reachability contract changed: $npc"}
 foreach($key in $keys){
   if(!$sourceKeys.ContainsKey($key) -or [string]::IsNullOrWhiteSpace($sourceKeys[$key]) -or $sourceKeys[$key] -match '\{\$'){throw "Missing/recursive own source $npc.$key"}
   $expect="Mods.$mod.TownNPCMood.$npc.$key"
   if($aliases[$key] -cne $expect){$bad+="Unresolved $npc.$key -> $($aliases[$key])"}
   # Existing YoungBrewer father/mother lines intentionally name the parents rather than interpolate NPCName.
   if($key -match 'NPC' -and !($npc -eq 'YoungBrewer' -and $key -in @('LoveNPC','LikeNPC')) -and $sourceKeys[$key] -notmatch '\{NPCName\}'){throw "Missing existing NPCName placeholder $npc.$key"}
   $checks++
 }
}
if($bad.Count){throw "$($bad.Count) unresolved native mood aliases; first: $($bad[0])"}
if($en -match '\{\$Mods\.AlchemistNPCLite\.TownNPCMood\.'){throw 'Unexpected additional Lite mood alias'}
"PASS: $checks native aliases on eight reachable NPCs resolve to existing own EN literals; no Lite mood reference; RU fallback contract retained."
