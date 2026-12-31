# Existing optional Paper Tube rule tuples, disabled rows and outer gates remain unchanged.
$ErrorActionPreference='Stop'
$s=Get-Content -Raw -LiteralPath (Join-Path $PSScriptRoot '../NPCs/ModGlobalNPC.cs')
$expected=@"
Calamity|DesertScourgeHead|PaperTube|
Calamity|Crabulon|PaperTube|, 2
Calamity|HiveMind|PaperTube|, 2
Calamity|PerforatorHive|PaperTube|, 2
Calamity|SlimeGodCore|PaperTube|, 3
Calamity|Cryogen|PaperTube2|, 3
Calamity|BrimstoneElemental|PaperTube2|, 3
Calamity|AquaticScourgeHead|PaperTube2|, 3
Calamity|SoulSeeker|PaperTube2|
Calamity|Leviathan|PaperTube2|, 3
Calamity|AstrumAureus|PaperTube3|, 2
Calamity|PlaguebringerGoliath|PaperTube3|, 2
Thorium|TheGrandThunderBirdv2|PaperTube|
Thorium|QueenJelly|PaperTube|, 2
Thorium|Viscount|PaperTube|, 3
Thorium|GraniteEnergyStorm|PaperTube|, 3
Thorium|TheBuriedWarrior|PaperTube|, 3
Thorium|ThePrimeScouter|PaperTube|, 3
Thorium|BoreanStriderPopped|PaperTube2|, 2
Thorium|FallenDeathBeholder2|PaperTube2|, 2
Thorium|LichHeadless|PaperTube2|, 3
Thorium|AbyssionReleased|PaperTube3|, 2
Spirit|Scarabeus|PaperTube|
Spirit|ReachBoss|PaperTube|, 2
Spirit|AncientFlyer|PaperTube|, 3
Spirit|SteamRaiderHead|PaperTube|, 3
Spirit|Dusking|PaperTube2|, 3
Spirit|Atlas|PaperTube3|, 2
"@
$expectedDisabled=@"
//	if (npc.type == (ModLoader.GetMod("Redemption").Find<ModNPC>("KingChicken").Type)) npcLoot.Add(ItemDropRule.Common(mod.ItemType("PaperTube")));
//	if (npc.type == (ModLoader.GetMod("Redemption").Find<ModNPC>("Thorn").Type)) npcLoot.Add(ItemDropRule.Common(mod.ItemType("PaperTube")));
//	if (npc.type == (ModLoader.GetMod("Redemption").Find<ModNPC>("TheKeeper").Type)) npcLoot.Add(ItemDropRule.Common(mod.ItemType("PaperTube"), 2));
//	if (npc.type == (ModLoader.GetMod("Redemption").Find<ModNPC>("XenomiteCrystalPhase2").Type)) npcLoot.Add(ItemDropRule.Common(mod.ItemType("PaperTube"), 3));
//	if (npc.type == (ModLoader.GetMod("Redemption").Find<ModNPC>("InfectedEye").Type)) npcLoot.Add(ItemDropRule.Common(mod.ItemType("PaperTube2"), 2));
//	if (npc.type == (ModLoader.GetMod("Redemption").Find<ModNPC>("KSCharge").Type)) npcLoot.Add(ItemDropRule.Common(mod.ItemType("PaperTube2"), 3));
//	if (npc.type == (ModLoader.GetMod("Redemption").Find<ModNPC>("VlitchCleaver").Type)) npcLoot.Add(ItemDropRule.Common(mod.ItemType("PaperTube2"), 4));
//	if (npc.type == (ModLoader.GetMod("Redemption").Find<ModNPC>("VlitchWormHead").Type)) npcLoot.Add(ItemDropRule.Common(mod.ItemType("PaperTube3"), 2));
//if (npc.type == (ModLoader.GetMod("SpiritMod").Find<ModNPC>("SpiritCore").Type)) npcLoot.Add(ItemDropRule.Common(Mod.FindItem("PaperTube2").Type, 3));
//if (npc.type == (ModLoader.GetMod("SpiritMod").Find<ModNPC>("IlluminantMaster").Type)) npcLoot.Add(ItemDropRule.Common(Mod.FindItem("PaperTube2").Type, 3));
"@
$a=$s.IndexOf('RegisterVanillaPaperTubes(npc.type, npcLoot);')
$b=$s.IndexOf('if (npc.type == NPCID.EyeofCthulhu && AlchemistNPCRebornAgain.modConfiguration.TornNotesDrop)', $a)
if($a -lt 0 -or $b -le $a){throw 'Optional tube table not found'}
$table=$s.Substring($a,$b-$a)
$pattern='(?m)^\s*if \(MatchesOptionalLootNpc\((Calamity|Thorium|Spirit), "([^"\r\n]+)", npc\.type\)\) npcLoot\.Add\(ItemDropRule\.Common\(Mod\.FindItem\("(PaperTube[23]?)"\)\.Type(, [0-9]+)?\)\);'
$rows=[regex]::Matches($table,$pattern)
if($rows.Count -ne 28){throw 'Expected exactly 28 active rows'}
$actual=($rows|ForEach-Object {$_.Groups[1].Value+'|'+$_.Groups[2].Value+'|'+$_.Groups[3].Value+'|'+$_.Groups[4].Value}) -join "`n"
if($actual -cne ($expected -replace '\r\n',"`n")){throw 'Optional Paper Tube tuple or ordering changed'}
$disabled=($table -split '\r?\n' | Where-Object {$_ -match '^\s*//\s*if .*PaperTube'}|ForEach-Object {$_.Trim()}) -join "`n"
if($disabled -cne ($expectedDisabled -replace '\r\n',"`n")){throw 'Disabled legacy rows changed'}
if($table -match '(?m)^\s*if\s*\(npc\.type.*\.Find<ModNPC>\('){throw 'An active throwing lookup remains in optional tube table'}
if($table -notmatch 'if\s*\(npc\.boss\s*&&\s*AlchemistNPCRebornAgain\.modConfiguration\.TinkererSpawn\)'){throw 'Outer existing configuration/boss gate changed'}
foreach($mod in 'Calamity','Thorium','Spirit'){if($table -notmatch ('if\s*\('+ $mod + '\s*!=\s*null\)')){throw "Existing optional mod gate changed: $mod"}}
Write-Output 'OPTIONAL_PAPER_TUBE_LOOKUP_PASS rows=28 disabled=10 gates=4 (shared resolver tested separately)'
