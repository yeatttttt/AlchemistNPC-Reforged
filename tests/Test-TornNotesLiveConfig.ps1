# Deterministic production rule registration contract; no engine startup, saves or network.
$ErrorActionPreference='Stop'
$s=Get-Content -Raw -LiteralPath (Join-Path $PSScriptRoot '../NPCs/ModGlobalNPC.cs')
$cfg=Get-Content -Raw -LiteralPath (Join-Path $PSScriptRoot '../ModConfig.cs')
if($cfg -notmatch '(?s)\[DefaultValue\(true\)\]\s*\[Label\("Torn Notes Drop toggle"\)\]\s*\[Tooltip\("True to enable Torn Notes drop, false to disable\. True by default"\)\]\s*public bool TornNotesDrop;'){throw 'Original live toggle metadata changed'}
if([regex]::Matches($s,'modConfiguration\??\.TornNotesDrop').Count -ne 1){throw 'Unexpected registration-time TornNotes config reference'}
$a=$s.IndexOf('private sealed class TornNotesEnabledCondition');$b=$s.IndexOf('private sealed class TinkererEnabledCondition',$a)
if($a -lt 0 -or $b -le $a){throw 'Missing exact condition/helper'}
$helpers=$s.Substring($a,$b-$a)
$a=$s.IndexOf('RegisterVanillaPaperTubes(npc.type, npcLoot);');$a=$s.IndexOf('if (npc.type == NPCID.EyeofCthulhu)',$a);$b=$s.IndexOf('RegisterVanillaReversivityCoins(npc.type, npcLoot);',$a)
if($a -lt 0 -or $b -le $a){throw 'Missing original non-Moon note rows'}
$rows=$s.Substring($a,$b-$a)
$a=$s.IndexOf('if (npc.type == NPCID.MoonLordCore)',$b);$b=$s.IndexOf('//if (npc.type == ModContent.NPCType<Operator>())',$a)
if($a -lt 0 -or $b -le $a){throw 'Missing Moon note row'}
$rows+=$s.Substring($a,$b-$a)
if([regex]::Matches($rows,'AddTornNoteDrop\(npcLoot,').Count -ne 9){throw 'Expected nine non-Twin registrations'}
$fixture=@"
using System;
using System.Collections.Generic;
using System.Linq;
namespace TornNotesLiveFixture {
 public struct DropAttemptInfo {public bool FinalTwin;}
 public interface IItemDropRuleCondition {bool CanDrop(DropAttemptInfo info);bool CanShowItemDropInUI();string GetConditionDescription();}
 public interface IItemDropRule {List<IItemDropRule> Children{get;}}
 public class LeadingConditionRule : IItemDropRule {public readonly IItemDropRuleCondition Gate;public List<IItemDropRule> Children{get;}=new List<IItemDropRule>();public LeadingConditionRule(IItemDropRuleCondition gate){Gate=gate;}public void OnSuccess(IItemDropRule r)=>Children.Add(r);}
 public class Leaf : IItemDropRule {public int Item,Denom,Min,Max;public List<IItemDropRule> Children{get;}=new List<IItemDropRule>();}
 public static class ItemDropRule {public static IItemDropRule NotScalingWithLuck(int id,int denom,int min=1,int max=1)=>new Leaf{Item=id,Denom=denom,Min=min,Max=max};}
 public class NPCLoot {public List<IItemDropRule> Rules=new List<IItemDropRule>();public void Add(IItemDropRule r)=>Rules.Add(r);}
 public class NPC {public int type;}
 public static class NPCID {public const int EyeofCthulhu=1,Creeper=2,EaterofWorldsBody=3,SkeletronHead=4,SkeletronPrime=5,Spazmatism=6,Retinazer=7,TheDestroyer=8,Plantera=9,Golem=10,MoonLordCore=11;}
 namespace Items.Notes {public class TornNote1{}public class TornNote2Piece{}public class TornNote3{}public class TornNote4{}public class TornNote5{}public class TornNote6{}public class TornNote7{}public class TornNote8{}public class TornNote9{}}
 public static class ModContent {public static int ItemType<T>(){string n=typeof(T).Name;return n=="TornNote2Piece"?2:int.Parse(n.Substring(8));}}
 public class Config {public bool TornNotesDrop;}
 public static class AlchemistNPCRebornAgain {public static Config modConfiguration;}
 public static class Actual {
  $helpers
  static int ItemType<T>()=>ModContent.ItemType<T>();
  public static NPCLoot Register(int type){var npc=new NPC{type=type};var npcLoot=new NPCLoot();$rows return npcLoot;}
 }
 public static class Test {
  static int checks;
  static void Check(bool success,string label){if(!success)throw new Exception(label);checks++;}
  static Leaf SingleLeaf(IItemDropRule r){while(r is LeadingConditionRule g){Check(g.Children.Count==1,"one child");r=g.Children[0];}return (Leaf)r;}
  static bool Eligible(IItemDropRule r,DropAttemptInfo info){while(r is LeadingConditionRule g){if(!g.Gate.CanDrop(info))return false;r=g.Children[0];}return true;}
  public static int Run(){int[] expected={0,1,2,2,3,4,5,5,6,7,8,9};foreach(bool? initial in new bool?[]{null,false,true}){AlchemistNPCRebornAgain.modConfiguration=initial==null?null:new Config{TornNotesDrop=initial.Value};var rules=new NPCLoot[12];for(int i=1;i<=11;i++){rules[i]=Actual.Register(i);Check(rules[i].Rules.Count==1,"exact one registered NPC="+i);var leaf=SingleLeaf(rules[i].Rules.Single());Check(leaf.Item==expected[i]&&leaf.Denom==1&&leaf.Min==1&&leaf.Max==1,"exact original mapping/count/chance");var outer=(LeadingConditionRule)rules[i].Rules[0];Check(outer.Gate.GetType().Name=="TornNotesEnabledCondition","live gate");Check((outer.Children[0] is LeadingConditionRule)==(i==6||i==7),"last Twin condition only Twins");}Check(Actual.Register(0).Rules.Count==0&&Actual.Register(12).Rules.Count==0,"unrelated NPC no note");
    foreach(bool? enabled in new bool?[]{false,true,false,null,true}){AlchemistNPCRebornAgain.modConfiguration=enabled==null?null:new Config{TornNotesDrop=enabled.Value};for(int i=1;i<=11;i++)foreach(bool final in new[]{false,true}){bool expect=enabled==true&&(i!=6&&i!=7||final);Check(Eligible(rules[i].Rules.Single(),new DropAttemptInfo{FinalTwin=final})==expect,"live toggle on SAME registration");}}
  }return checks;}
 }
}
namespace Terraria.GameContent.ItemDropRules.Conditions {public class MissingTwin : TornNotesLiveFixture.IItemDropRuleCondition {public bool CanDrop(TornNotesLiveFixture.DropAttemptInfo info)=>info.FinalTwin;public bool CanShowItemDropInUI()=>true;public string GetConditionDescription()=>null;}}
"@
Add-Type -TypeDefinition $fixture -Language CSharp
$n=[TornNotesLiveFixture.Test]::Run()
Write-Output "TORN_NOTES_LIVE_CONFIG_PASS checks=$n NPC_rules=11 registration_null_false_true; same rules toggle live; fake native types no game"
