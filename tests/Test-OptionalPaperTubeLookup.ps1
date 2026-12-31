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
$b=$s.IndexOf('if (npc.type == NPCID.EyeofCthulhu)', $a)
if($a -lt 0 -or $b -le $a){throw 'Optional tube table not found'}
$table=$s.Substring($a,$b-$a)
$pattern='(?m)^\s*if \(MatchesOptionalLootNpc\((Calamity|Thorium|Spirit), "([^"\r\n]+)", npc\.type\)\) AddOptionalPaperTubeRule\(npcLoot, ItemDropRule\.Common\(Mod\.FindItem\("(PaperTube[23]?)"\)\.Type(, [0-9]+)?\)\);'
$rows=[regex]::Matches($table,$pattern)
if($rows.Count -ne 28){throw 'Expected exactly 28 active rows'}
$actual=($rows|ForEach-Object {$_.Groups[1].Value+'|'+$_.Groups[2].Value+'|'+$_.Groups[3].Value+'|'+$_.Groups[4].Value}) -join "`n"
if($actual -cne ($expected -replace '\r\n',"`n")){throw 'Optional Paper Tube tuple or ordering changed'}
$disabled=($table -split '\r?\n' | Where-Object {$_ -match '^\s*//\s*if .*PaperTube'}|ForEach-Object {$_.Trim()}) -join "`n"
if($disabled -cne ($expectedDisabled -replace '\r\n',"`n")){throw 'Disabled legacy rows changed'}
if($table -match '(?m)^\s*if\s*\(npc\.type.*\.Find<ModNPC>\('){throw 'An active throwing lookup remains in optional tube table'}
if($table -notmatch 'if\s*\(npc\.boss\)'){throw 'Outer existing boss gate changed'}
foreach($mod in 'Calamity','Thorium','Spirit'){if($table -notmatch ('if\s*\('+ $mod + '\s*!=\s*null\)')){throw "Existing optional mod gate changed: $mod"}}
if($table -match 'modConfiguration\s*\??\.\s*TinkererSpawn'){throw 'Config must not gate registration'}
$cfg=Get-Content -Raw -LiteralPath (Join-Path $PSScriptRoot '../ModConfig.cs')
if($cfg -notmatch '(?s)\[DefaultValue\(true\)\]\s*\[Label\("Tinkerer Spawn toggle"\)\]\s*\[Tooltip\("True to enable Tinkerer NPC spawn, false to disable\. True by default"\)\]\s*public bool TinkererSpawn;'){throw 'Original live toggle metadata changed'}
$start=$s.IndexOf('private sealed class TinkererEnabledCondition')
$end=$s.IndexOf('private static void AddVanillaPaperTubeDrop(', $start)
if($start -lt 0 -or $end -le $start){throw 'Condition/helper boundary missing'}
$helpers=$s.Substring($start,$end-$start)
$start=$s.IndexOf('private static bool MatchesOptionalLootNpc(')
$end=$s.IndexOf('public override void ModifyNPCLoot(', $start)
if($start -lt 0 -or $end -le $start){throw 'Matcher boundary missing'}
$helpers+=$s.Substring($start,$end-$start)
$block=$table.Substring($table.IndexOf(';')+1)
# Fixture rows are generated from the pre-change literal snapshot above, not from new source.
$cases=($expected -split '\r?\n'|ForEach-Object {'"'+$_+'"'}) -join ','
$fixture=@"
using System;
using System.Collections.Generic;
namespace OptionalTubeLiveFixture {
 public struct DropAttemptInfo {}
 public interface IItemDropRuleCondition {bool CanDrop(DropAttemptInfo info);bool CanShowItemDropInUI();string GetConditionDescription();}
 public interface IItemDropRule {}
 public class LeadingConditionRule:IItemDropRule { public readonly IItemDropRuleCondition Gate;public readonly List<IItemDropRule> Children=new List<IItemDropRule>();public LeadingConditionRule(IItemDropRuleCondition gate){Gate=gate;}public void OnSuccess(IItemDropRule rule)=>Children.Add(rule);}
 public class Leaf:IItemDropRule {public int Item,Denom,Min,Max;}
 public static class ItemDropRule {public static IItemDropRule Common(int id,int denom=1,int min=1,int max=1)=>new Leaf{Item=id,Denom=denom,Min=min,Max=max};}
 public class NPCLoot {public readonly List<IItemDropRule> Rules=new List<IItemDropRule>();public void Add(IItemDropRule rule)=>Rules.Add(rule);}
 public class NPC {public bool boss; public int type;}
 public class ModNPC {public int Type;}
 public class ModItem {public int Type;}
 public class Mod {
  public readonly Dictionary<string,object> Entries=new Dictionary<string,object>();
  public bool TryFind<T>(string name,out T result) where T:class {object v;Entries.TryGetValue(name,out v); result=v as T;return result!=null;}
  public ModItem FindItem(string name)=>new ModItem{Type=name=="PaperTube"?1:name=="PaperTube2"?2:name=="PaperTube3"?3:throw new Exception("unexpected item")};
 }
 public class Config {public bool TinkererSpawn;}
 public static class AlchemistNPCRebornAgain {public static Config modConfiguration;}
 public class Actual {
  private readonly Mod Mod=new Mod();
  $helpers
  public NPCLoot Register(int id,bool boss,Mod Calamity,Mod Thorium,Mod Spirit){var npc=new NPC{type=id,boss=boss};var npcLoot=new NPCLoot();$block return npcLoot;}
 }
 public static class Test {
  static int checks;
  static void Check(bool success,string msg){if(!success)throw new Exception(msg);checks++;}
  static Mod Select(string name,Mod c,Mod t,Mod s)=>name=="Calamity"?c:name=="Thorium"?t:s;
  static void Set(bool? enabled)=>AlchemistNPCRebornAgain.modConfiguration=enabled.HasValue?new Config{TinkererSpawn=enabled.Value}:null;
  public static int Run(){
   string[] rows={$cases};var actual=new Actual();
   foreach(bool? initial in new bool?[]{null,false,true}){
    var c=new Mod();var t=new Mod();var s=new Mod();
    for(int i=0;i<rows.Length;i++){var a=rows[i].Split('|');Select(a[0],c,t,s).Entries.Add(a[1],new ModNPC{Type=1000+i});}
    for(int i=0;i<rows.Length;i++){
     var a=rows[i].Split('|');int id=1000+i;int tier=a[2]=="PaperTube"?1:a[2]=="PaperTube2"?2:3;int denom=a[3]==""?1:int.Parse(a[3].Substring(2));
     Set(initial);var loot=actual.Register(id,true,c,t,s);
     Check(loot.Rules.Count==1,"one registration independent of initial config");
     var gate=loot.Rules[0] as LeadingConditionRule;
     Check(gate!=null && gate.Gate.GetType().Name=="TinkererEnabledCondition" && gate.Children.Count==1,"single live condition");
     var leaf=gate.Children[0] as Leaf;
     Check(leaf!=null && leaf.Item==tier && leaf.Denom==denom && leaf.Min==1 && leaf.Max==1,"exact old tier/chance/default stack");
     foreach(bool? enabled in new bool?[]{false,true,false,null,true}){Set(enabled);Check(gate.Gate.CanDrop(new DropAttemptInfo())==(enabled==true),"same rule reads current config");}
     Check(actual.Register(id,false,c,t,s).Rules.Count==0,"nonboss preserved");
     Check(actual.Register(id,true,a[0]=="Calamity"?null:c,a[0]=="Thorium"?null:t,a[0]=="Spirit"?null:s).Rules.Count==0,"missing mod");
     var owner=Select(a[0],c,t,s);var old=owner.Entries[a[1]];
     owner.Entries.Remove(a[1]);Check(actual.Register(id,true,c,t,s).Rules.Count==0,"missing name");
     owner.Entries[a[1]]=new object();Check(actual.Register(id,true,c,t,s).Rules.Count==0,"wrong content kind");
     owner.Entries[a[1]]=new ModNPC{Type=9000+i};Check(actual.Register(id,true,c,t,s).Rules.Count==0,"wrong type");
     owner.Entries[a[1]]=old;
    }
    Check(actual.Register(9999,true,c,t,s).Rules.Count==0,"unrelated boss");
   }
   return checks;
  }
 }
}
"@
Add-Type -TypeDefinition $fixture -Language CSharp
$n=[OptionalTubeLiveFixture.Test]::Run()
Write-Output "OPTIONAL_PAPER_TUBE_LOOKUP_PASS rows=28 disabled=10 gates=4 live_checks=$n"
