# Preserve the exact existing optional coin mappings; fail closed if an optional NPC is absent.
$ErrorActionPreference='Stop'
$s=Get-Content -Raw -LiteralPath (Join-Path $PSScriptRoot '../NPCs/ModGlobalNPC.cs')
$expected=@"
Calamity|DesertScourgeHead|1|Main.rand.Next(1,3)
Calamity|Crabulon|1|Main.rand.Next(3,6)
Calamity|HiveMind|1|Main.rand.Next(6,9)
Calamity|PerforatorHive|1|Main.rand.Next(6,9)
Calamity|SlimeGodCore|2|Main.rand.Next(2,3)
Calamity|Cryogen|2|Main.rand.Next(6,9)
Calamity|BrimstoneElemental|3|Main.rand.Next(3,6)
Calamity|AquaticScourgeHead|3|Main.rand.Next(3,6)
Calamity|SoulSeeker|3|Main.rand.Next(2,3)
Calamity|Leviathan|3|Main.rand.Next(12,15)
Calamity|AstrumAureus|3|Main.rand.Next(9,12)
Calamity|PlaguebringerGoliath|4|Main.rand.Next(3,6)
Calamity|RavagerBody|4|Main.rand.Next(3,6)
Calamity|AstrumDeusHead|4|Main.rand.Next(5,7)
Calamity|ProfanedGuardianCommander|5|Main.rand.Next(6,9)
Calamity|ProfanedGuardianDefender|4|Main.rand.Next(6,9)
Calamity|ProfanedGuardianHealer|4|Main.rand.Next(6,9)
Calamity|Providence|5|Main.rand.Next(12,15)
Calamity|CeaselessVoid|6|1
Calamity|StormWeaverHead|6|1
Calamity|Signus|6|1
Calamity|Polterghast|6|Main.rand.Next(4,6)
Calamity|OldDuke|6|Main.rand.Next(5,7)
Calamity|DevourerofGodsHead|6|Main.rand.Next(6,9)
Calamity|Bumblefuck|5|Main.rand.Next(3,6)
Calamity|Yharon|6|Main.rand.Next(12,15)
Calamity|SupremeCalamitas|6|66
Thorium|TheGrandThunderBirdv2|1|Main.rand.Next(1,2)
Thorium|QueenJelly|1|Main.rand.Next(3,6)
Thorium|Viscount|1|Main.rand.Next(5,7)
Thorium|GraniteEnergyStorm|1|Main.rand.Next(6,9)
Thorium|TheBuriedWarrior|1|Main.rand.Next(6,9)
Thorium|ThePrimeScouter|1|Main.rand.Next(9,12)
Thorium|BoreanStriderPopped|2|Main.rand.Next(2,3)
Thorium|FallenDeathBeholder2|2|Main.rand.Next(3,6)
Thorium|LichHeadless|3|Main.rand.Next(3,6)
Thorium|AbyssionReleased|4|Main.rand.Next(3,6)
Thorium|RealityBreaker|4|33
Spirit|Scarabeus|1|Main.rand.Next(2,3)
Spirit|ReachBoss|1|Main.rand.Next(6,9)
Spirit|AncientFlyer|1|Main.rand.Next(9,12)
Spirit|SteamRaiderHead|2|Main.rand.Next(3,6)
Spirit|Dusking|3|Main.rand.Next(3,6)
Spirit|Atlas|4|Main.rand.Next(6,9)
"@
$expectedDisabled=@"
//if (npc.type == (ModLoader.GetMod("SpiritMod").Find<ModNPC>("SpiritCore").Type)) {npcLoot.Add(ItemDropRule.Common(ModContent.ItemType<Items.Misc.ReversivityCoinTier3>(), Main.rand.Next(3,6)));}
//if (npc.type == (ModLoader.GetMod("SpiritMod").Find<ModNPC>("IlluminantMaster").Type)) {npcLoot.Add(ItemDropRule.Common(ModContent.ItemType<Items.Misc.ReversivityCoinTier3>(), Main.rand.Next(6,9)));}
//if (npc.type == (ModLoader.GetMod("SpiritMod").Find<ModNPC>("Overseer").Type)) {npcLoot.Add(ItemDropRule.Common(ModContent.ItemType<Items.Misc.ReversivityCoinTier4>(), 33));}
"@
$a=$s.IndexOf('RegisterVanillaReversivityCoins(npc.type, npcLoot);')
if($a -lt 0){throw 'Optional coin table not found'}
$table=$s.Substring($a)
$pattern='(?m)^\s*if \(MatchesOptionalReversivityNpc\((Calamity|Thorium|Spirit), "([^"\r\n]+)", npc\.type\)\) \{npcLoot\.Add\(ItemDropRule\.Common\(ModContent\.ItemType<Items\.Misc\.ReversivityCoinTier([1-6])>\(\),\s*(.*?)\)\);\}'
$rows=[regex]::Matches($table,$pattern)
if($rows.Count -ne 44){throw 'Expected exactly 44 active rows'}
$actual=($rows|ForEach-Object {$_.Groups[1].Value+'|'+$_.Groups[2].Value+'|'+$_.Groups[3].Value+'|'+$_.Groups[4].Value}) -join "`n"
if($actual -cne ($expected -replace '\r\n',"`n")){throw 'Optional loot tuple or ordering changed'}
$disabled=($table -split '\r?\n' | Where-Object {$_ -match '^\s*//if .*ReversivityCoinTier'}|ForEach-Object {$_.Trim()}) -join "`n"
if($disabled -cne ($expectedDisabled -replace '\r\n',"`n")){throw 'Disabled legacy rows changed'}
if($table -match '(?m)^\s*if\s*\(npc\.type.*\.Find<ModNPC>\('){throw 'An active throwing lookup remains in optional coin table'}
$start=$s.IndexOf('private static bool MatchesOptionalReversivityNpc(')
$end=$s.IndexOf('public override void ModifyNPCLoot(', $start)
if($start -lt 0 -or $end -le $start){throw 'Matcher boundary missing'}
$helper=$s.Substring($start,$end-$start)
$fixture=@"
using System;
namespace OptionalCoinContract {
 public class ModNPC {public int Type;}
 public class Mod {
  public int Calls; public object Registered; public string RegisteredName;
  public bool TryFind<T>(string name,out T result) where T:class {Calls++;result=(name==RegisteredName?Registered:null) as T;return result!=null;}
 }
 public static class Test {
  $helper
  static int checks;
  static void Check(bool result,string label){if(!result)throw new Exception(label);checks++;}
  public static int Run(){foreach(int id in new[]{1,10,678,4096})foreach(string name in new[]{"DesertScourgeHead","QueenJelly","Atlas"}){
    Check(!MatchesOptionalReversivityNpc(null,name,id),"missing mod");
    Mod mod=new Mod{RegisteredName="Renamed",Registered=new ModNPC{Type=id}};
    Check(!MatchesOptionalReversivityNpc(mod,name,id),"renamed NPC");Check(mod.Calls==1,"one lookup");
    mod=new Mod{RegisteredName=name,Registered=new object()};Check(!MatchesOptionalReversivityNpc(mod,name,id),"wrong content kind");
    mod=new Mod{RegisteredName=name,Registered=new ModNPC{Type=id+1}};Check(!MatchesOptionalReversivityNpc(mod,name,id),"wrong NPC type");
    mod=new Mod{RegisteredName=name,Registered=new ModNPC{Type=id}};Check(MatchesOptionalReversivityNpc(mod,name,id),"exact NPC type");
  }return checks;}
 }
}
"@
Add-Type -TypeDefinition $fixture -Language CSharp
$checks=[OptionalCoinContract.Test]::Run()
Write-Output "OPTIONAL_REVERSIVITY_LOOKUP_PASS rows=44 disabled=3 resolver_checks=$checks"
