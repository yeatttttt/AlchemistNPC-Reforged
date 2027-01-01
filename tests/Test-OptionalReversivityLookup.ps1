# Preserve identities/tiers/order and original inclusive coin quantities; use live Expert/config gates.
$ErrorActionPreference='Stop'
$s=Get-Content -Raw -LiteralPath (Join-Path $PSScriptRoot '../NPCs/ModGlobalNPC.cs')
$expected=@"
Calamity|DesertScourgeHead|1|1|2
Calamity|Crabulon|1|3|5
Calamity|HiveMind|1|6|8
Calamity|PerforatorHive|1|6|8
Calamity|SlimeGodCore|2|2|2
Calamity|Cryogen|2|6|8
Calamity|BrimstoneElemental|3|3|5
Calamity|AquaticScourgeHead|3|3|5
Calamity|SoulSeeker|3|2|2
Calamity|Leviathan|3|12|14
Calamity|AstrumAureus|3|9|11
Calamity|PlaguebringerGoliath|4|3|5
Calamity|RavagerBody|4|3|5
Calamity|AstrumDeusHead|4|5|6
Calamity|ProfanedGuardianCommander|5|6|8
Calamity|ProfanedGuardianDefender|4|6|8
Calamity|ProfanedGuardianHealer|4|6|8
Calamity|Providence|5|12|14
Calamity|CeaselessVoid|6|1|1
Calamity|StormWeaverHead|6|1|1
Calamity|Signus|6|1|1
Calamity|Polterghast|6|4|5
Calamity|OldDuke|6|5|6
Calamity|DevourerofGodsHead|6|6|8
Calamity|Dragonfolly|5|3|5
Calamity|Yharon|6|12|14
Calamity|SupremeCalamitas|6|66|66
Thorium|TheGrandThunderBirdv2|1|1|1
Thorium|QueenJelly|1|3|5
Thorium|Viscount|1|5|6
Thorium|GraniteEnergyStorm|1|6|8
Thorium|TheBuriedWarrior|1|6|8
Thorium|ThePrimeScouter|1|9|11
Thorium|BoreanStriderPopped|2|2|2
Thorium|FallenDeathBeholder2|2|3|5
Thorium|LichHeadless|3|3|5
Thorium|AbyssionReleased|4|3|5
Thorium|RealityBreaker|4|33|33
Spirit|Scarabeus|1|2|2
Spirit|ReachBoss|1|6|8
Spirit|AncientFlyer|1|9|11
Spirit|SteamRaiderHead|2|3|5
Spirit|Dusking|3|3|5
Spirit|Atlas|4|6|8
"@
$expectedDisabled=@"
//if (npc.type == (ModLoader.GetMod("SpiritMod").Find<ModNPC>("SpiritCore").Type)) {npcLoot.Add(ItemDropRule.Common(ModContent.ItemType<Items.Misc.ReversivityCoinTier3>(), Main.rand.Next(3,6)));}
//if (npc.type == (ModLoader.GetMod("SpiritMod").Find<ModNPC>("IlluminantMaster").Type)) {npcLoot.Add(ItemDropRule.Common(ModContent.ItemType<Items.Misc.ReversivityCoinTier3>(), Main.rand.Next(6,9)));}
//if (npc.type == (ModLoader.GetMod("SpiritMod").Find<ModNPC>("Overseer").Type)) {npcLoot.Add(ItemDropRule.Common(ModContent.ItemType<Items.Misc.ReversivityCoinTier4>(), 33));}
"@
$a=$s.IndexOf('RegisterVanillaReversivityCoins(npc.type, npcLoot);')
if($a -lt 0){throw 'Optional coin table not found'}
$table=$s.Substring($a)
$pattern='(?m)^\s*if \(MatchesOptionalLootNpc\((Calamity|Thorium|Spirit), "([^"\r\n]+)", npc\.type\)\) \{AddVanillaCoinDrop\(npcLoot, ModContent\.ItemType<Items\.Misc\.ReversivityCoinTier([1-6])>\(\),\s*(\d+),\s*(\d+)\);\}'
$rows=[regex]::Matches($table,$pattern)
if($rows.Count -ne 44){throw 'Expected exactly 44 active rows'}
$actual=($rows|ForEach-Object {$_.Groups[1].Value+'|'+$_.Groups[2].Value+'|'+$_.Groups[3].Value+'|'+$_.Groups[4].Value+'|'+$_.Groups[5].Value}) -join "`n"
if($actual -cne ($expected -replace '\r\n',"`n")){throw 'Optional loot tuple or ordering changed'}
$disabled=($table -split '\r?\n' | Where-Object {$_ -match '^\s*//if .*ReversivityCoinTier'}|ForEach-Object {$_.Trim()}) -join "`n"
if($disabled -cne ($expectedDisabled -replace '\r\n',"`n")){throw 'Disabled legacy rows changed'}
if($table -match '(?m)^\s*if\s*\(npc\.type.*\.Find<ModNPC>\('){throw 'An active throwing lookup remains in optional coin table'}
$start=$s.IndexOf('private static bool MatchesOptionalLootNpc(')
$end=$s.IndexOf('public override void ModifyNPCLoot(', $start)
if($start -lt 0 -or $end -le $start){throw 'Matcher boundary missing'}
$helper=$s.Substring($start,$end-$start)
# Extract shared production gate and rule registration, plus actual optional rows.
$g0=$s.IndexOf('private sealed class ReversivityCoinCondition')
$g1=$s.IndexOf('private static void RegisterVanillaReversivityCoins(', $g0)
if($g0 -lt 0 -or $g1 -le $g0){throw 'shared helper boundary'}
$shared=$s.Substring($g0,$g1-$g0)
$z0=$s.IndexOf('if (Calamity != null)', $a)
$z1=$s.IndexOf('if (npc.type == NPCID.MoonLordCore)', $z0)
if($z0 -lt 0 -or $z1 -le $z0){throw 'optional body boundary'}
$body=$s.Substring($z0,$z1-$z0)
# Active code must never sample amount at registration or use a chance denominator.
$active=($body -split '\r?\n'|Where-Object {$_ -notmatch '^\s*//'}) -join "`n"
if($active -match 'Main\.rand|ItemDropRule\.Common\('){throw 'Optional coin chance/registration RNG remains'}
$fixture=@"
using System;
using System.Collections.Generic;
using System.Linq;
namespace OptionalCoinContract {
 public class ModNPC {public int Type;}
 public class Mod {
  public int Calls; public object Registered; public string RegisteredName;
  public bool TryFind<T>(string name,out T result) where T:class {Calls++;result=(name==RegisteredName?Registered:null) as T;return result!=null;}
 }
 public class NPC {public int type;}
 public class DropAttemptInfo {public bool IsExpertMode;}
 public interface IItemDropRuleCondition {bool CanDrop(DropAttemptInfo info);bool CanShowItemDropInUI();string GetConditionDescription();}
 public interface IItemDropRule {}
 public class CoinRule:IItemDropRule { public int Item,Denominator,Min,Max;public bool NoLuck;}
 public static class ItemDropRule {
  public static IItemDropRule NotScalingWithLuck(int item,int denominator,int min,int max)=>new CoinRule{Item=item,Denominator=denominator,Min=min,Max=max,NoLuck=true};
 }
 public class LeadingConditionRule:IItemDropRule {
  public IItemDropRuleCondition Condition;
  public List<IItemDropRule> Children=new List<IItemDropRule>();
  public LeadingConditionRule(IItemDropRuleCondition c){Condition=c;}
  public void OnSuccess(IItemDropRule rule){Children.Add(rule);}
 }
 public class NPCLoot {public List<IItemDropRule> Rules=new List<IItemDropRule>();public void Add(IItemDropRule rule){Rules.Add(rule);}}
 public class Config {public bool CoinsDrop;}
 public static class AlchemistNPCReforged {public static Config modConfiguration;}
 public static class ModContent {public static int ItemType<T>()=>int.Parse(typeof(T).Name.Substring(typeof(T).Name.Length-1));}
 namespace Items.Misc {
  public class ReversivityCoinTier1{} public class ReversivityCoinTier2{} public class ReversivityCoinTier3{}
  public class ReversivityCoinTier4{} public class ReversivityCoinTier5{} public class ReversivityCoinTier6{}
 }
 public static class Test {
  $helper
  $shared
  static void RegisterOptional(NPC npc,NPCLoot npcLoot,Mod Calamity,Mod Thorium,Mod Spirit) {
   $body
  }
  static int ExtractedRuleGraph(){
   int start=checks;
   string expected=@"$expected";
   foreach(var row in expected.Split(new[]{'\r','\n'},StringSplitOptions.RemoveEmptyEntries)){
    var cells=row.Split('|');string provider=cells[0],name=cells[1];int tier=int.Parse(cells[2]),lo=int.Parse(cells[3]),hi=int.Parse(cells[4]);
    Mod match=new Mod{RegisteredName=name,Registered=new ModNPC{Type=123}};
    Mod calamity=provider=="Calamity"?match:null,thorium=provider=="Thorium"?match:null,spirit=provider=="Spirit"?match:null;
    var loot=new NPCLoot();AlchemistNPCReforged.modConfiguration=null;
    RegisterOptional(new NPC{type=123},loot,calamity,thorium,spirit);
    Check(loot.Rules.Count==1,"one gated rule: "+name);
    var gate=loot.Rules.Single() as LeadingConditionRule;
    Check(gate!=null&&gate.Children.Count==1,"single gated child: "+name);
    var coins=gate.Children.Single() as CoinRule;
    Check(coins!=null&&coins.Item==tier&&coins.Denominator==1&&coins.Min==lo&&coins.Max==hi&&coins.NoLuck,"exact stack/luck contract: "+name);
    foreach(bool expert in new[]{false,true})foreach(bool? cfg in new bool?[]{null,false,true}){
     AlchemistNPCReforged.modConfiguration=cfg.HasValue?new Config{CoinsDrop=cfg.Value}:null;
     Check(gate.Condition.CanDrop(new DropAttemptInfo{IsExpertMode=expert})==(expert&&cfg==true),"live Expert/config gate: "+name);
    }
    var absent=new NPCLoot();RegisterOptional(new NPC{type=124},absent,calamity,thorium,spirit);
    Check(absent.Rules.Count==0,"wrong NPC stays absent: "+name);
    var noMod=new NPCLoot();RegisterOptional(new NPC{type=123},noMod,null,null,null);
    Check(noMod.Rules.Count==0,"absent mods stay absent: "+name);
   }
   var obsolete=new NPCLoot();
   var oldName=new Mod{RegisteredName="Bumblefuck",Registered=new ModNPC{Type=123}};
   RegisterOptional(new NPC{type=123},obsolete,oldName,null,null);
   Check(obsolete.Rules.Count==0,"obsolete Calamity NPC name does not substitute for Dragonfolly");
   return checks-start;
  }
  static int checks;
  static void Check(bool result,string label){if(!result)throw new Exception(label);checks++;}
  public static int Run(){foreach(int id in new[]{1,10,678,4096})foreach(string name in new[]{"DesertScourgeHead","QueenJelly","Atlas"}){
    Check(!MatchesOptionalLootNpc(null,name,id),"missing mod");
    Mod mod=new Mod{RegisteredName="Renamed",Registered=new ModNPC{Type=id}};
    Check(!MatchesOptionalLootNpc(mod,name,id),"renamed NPC");Check(mod.Calls==1,"one lookup");
    mod=new Mod{RegisteredName=name,Registered=new object()};Check(!MatchesOptionalLootNpc(mod,name,id),"wrong content kind");
    mod=new Mod{RegisteredName=name,Registered=new ModNPC{Type=id+1}};Check(!MatchesOptionalLootNpc(mod,name,id),"wrong NPC type");
    mod=new Mod{RegisteredName=name,Registered=new ModNPC{Type=id}};Check(MatchesOptionalLootNpc(mod,name,id),"exact NPC type");
  }ExtractedRuleGraph();return checks;}
 }
}
namespace Terraria.GameContent.ItemDropRules.Conditions {public class IsExpert {public string GetConditionDescription()=>"Expert";}}
"@
Add-Type -TypeDefinition $fixture -Language CSharp
$checks=[OptionalCoinContract.Test]::Run()
Write-Output "OPTIONAL_REVERSIVITY_LOOKUP_PASS rows=44 disabled=3 resolver_and_rule_graph_checks=$checks"
