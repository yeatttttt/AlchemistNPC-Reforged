param([string]$Source = (Join-Path $PSScriptRoot '../NPCs/BillCipher.cs'))
$ErrorActionPreference = 'Stop'
$text = Get-Content -LiteralPath $Source -Raw
# The actual production hooks must register rules, not spawn items at load or BossLoot.
$head = $text.IndexOf('public override void ModifyNPCLoot(NPCLoot npcLoot)')
if ($head -lt 0) { throw 'Required native hooks absent' }
$tail = $text.IndexOf('public override void BossLoot(ref string name, ref int potionType)', $head)
if ($head -lt 0 -or $tail -le $head) { throw 'Required native hooks absent' }
$loot = $text.Substring($head, $tail - $head).Replace('public override','public')
$heal = [regex]::Match($text.Substring($tail), 'public override void BossLoot\(ref string name, ref int potionType\)\s*\{[^{}]*\}').Value.Replace('public override','public')
if (!$heal -or $loot -match 'Item\.NewItem|Main\.expertMode|GetSource_' -or $heal -match 'Item\.NewItem|GetSource_') { throw 'Death drops must be registered once, not spawned by loading or BossLoot' }
# Actual methods compiled against a tiny explicit model of the pinned tML rule semantics.
# BossBag=expert-mode branch; Conditions.NotExpert=normal only. Not a native run.
$fixture = @"
using System;
using System.Collections.Generic;
using System.Linq;
namespace BillCipherLootFixture {
 public class Rule { public string Id; public int Qty, Chance; public bool ExpertOnly; public virtual void Collect(bool expert, List<string> drops){if(!ExpertOnly||expert)drops.Add(Id+":"+Qty+":"+Chance);} }
 public static class Conditions { public class NotExpert{} }
 public class LeadingConditionRule:Rule {
  public List<Rule> Children=new List<Rule>();
  public LeadingConditionRule(Conditions.NotExpert c){}
  public void OnSuccess(Rule r){Children.Add(r);}
  public override void Collect(bool expert,List<string> drops){if(!expert)foreach(var c in Children)c.Collect(expert,drops);}
 }
 public static class ItemDropRule {
  public static Rule BossBag(string id)=>new Rule{Id=id,Qty=1,Chance=1,ExpertOnly=true};
  public static Rule Common(string id,int chance=1,int min=1,int max=1){if(min!=max)throw new Exception("variable quantity");return new Rule{Id=id,Qty=min,Chance=chance};}
 }
 public static class ItemID{public const string PlatinumCoin="PlatinumCoin";public const int SuperHealingPotion=499;}
 public static class ModContent{public static string ItemType<T>()=>typeof(T).Name;}
 public static class Items{ public static class Misc{public class BillCipherBag{} public class BillSoul{}}public static class Weapons{public class GoldenKnuckles{} public class WrathOfTheCelestial{} public class LaserCannon{}}public static class Equippable{public class GrapplingHookGunItem{}}}
 public class NPCLoot {
  public List<Rule> Roots=new List<Rule>();public void Add(Rule r){Roots.Add(r);}
  public string[] Death(bool expert){var drops=new List<string>();foreach(var rule in Roots)rule.Collect(expert,drops);return drops.ToArray();}
 }
 public class Fixture {
  $loot
  $heal
  static void Require(bool good,string description){if(!good)throw new Exception(description);}
  public static int Run(){
   var fixture=new Fixture();var graph=new NPCLoot();fixture.ModifyNPCLoot(graph);
   Require(graph.Roots.Count==2,"exact two root registrations");
   Require(graph.Roots[0].ExpertOnly && graph.Roots[0].Id=="BillCipherBag","native expert branch only");
   Require(graph.Roots[1] is LeadingConditionRule && ((LeadingConditionRule)graph.Roots[1]).Children.Count==6,"six normal rewards only");
   var expected=new[]{"GoldenKnuckles:1:1","WrathOfTheCelestial:1:1","LaserCannon:1:1","GrapplingHookGunItem:1:1","BillSoul:1:1","PlatinumCoin:25:1"};
   Require(graph.Death(false).SequenceEqual(expected),"Classic exact rewards and amounts");
   Require(graph.Death(true).SequenceEqual(new[]{"BillCipherBag:1:1"}),"Expert exact bag only");
   Require(graph.Death(true).SequenceEqual(new[]{"BillCipherBag:1:1"}),"Master expert branch bag only");
   Require(graph.Death(false).SequenceEqual(expected),"mode change after registration, no stale mode");
   var name="BillCipher";int potion=0;fixture.BossLoot(ref name,ref potion);
   Require(name=="BillCipher"&&potion==ItemID.SuperHealingPotion,"healing potion selection unchanged");
   return 8;
  }
 }
}
"@
Add-Type -TypeDefinition $fixture
Write-Output ("BILL_CIPHER_NATIVE_DEATH_LOOT_PASS " + [BillCipherLootFixture.Fixture]::Run() + " focused rule-contract cases (synthetic)")