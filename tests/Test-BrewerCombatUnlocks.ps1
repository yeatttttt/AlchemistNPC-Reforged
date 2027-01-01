# Original Brewer Shop1 combat potion unlocks, actual production registrations.
# Pinned tML Condition semantics: DownedSkeletron => NPC.downedBoss3; Hardmode => Main.hardMode.
# No game, saves, network, or optional mod execution.
$ErrorActionPreference='Stop'
$root=Join-Path $PSScriptRoot '..'
$source=Get-Content -Raw -LiteralPath (Join-Path $root 'NPCs/Brewer.cs')
$start=$source.IndexOf('var shop = new NPCShop(Type, SHOP_1)')
$end=$source.IndexOf('shop.Register();',[Math]::Max(0,$start))
if($start -lt 0 -or $end -le $start){throw 'Missing vanilla Brewer shop'}
$base=$source.Substring($start,$end-$start)
$offers=[regex]::Match($base,'(?s)\.Add\(new Item\(ItemID\.WrathPotion\).*?(?=\.Add\(new Item\(ItemID\.FishingPotion\))').Value
if(!$offers){throw 'Missing adjacent combat potion registration'}
foreach($name in @('WrathPotion','RagePotion','LifeforcePotion','InfernoPotion','StinkPotion','LovePotion')){
    if([regex]::Matches($source,('new Item\(ItemID\.'+$name+'\)')).Count -ne 1){throw "Duplicate/missing $name"}
}
$fixture=@"
using System;
using System.Linq;
using System.Collections.Generic;
namespace BrewerCombatFixture {
 public static class Main {public static bool hardMode;}
 public static class NPC {public static bool downedBoss2,downedBoss3;}
 public static class ItemID {public const int WrathPotion=1,RagePotion=2,LifeforcePotion=3,InfernoPotion=4,StinkPotion=5,LovePotion=6;}
 public class Item {public int type,shopCustomPrice;public Item(int t){type=t;}}
 public class Condition {
  public Func<bool> Predicate;private Condition(Func<bool> p){Predicate=p;}
  public static readonly Condition Hardmode=new Condition(()=>Main.hardMode),DownedSkeletron=new Condition(()=>NPC.downedBoss3),DownedEowOrBoc=new Condition(()=>NPC.downedBoss2);
 }
 public class NPCShop {
  public List<(Item item,Condition condition)> Entries=new List<(Item,Condition)>();
  public NPCShop Add(Item item,Condition condition=null){Entries.Add((item,condition));return this;}
 }
 public static class Test {
  public static int Run(){
   int checks=0;
   foreach(bool initial in new[]{false,true}){
    Main.hardMode=NPC.downedBoss2=NPC.downedBoss3=initial;
    var shop=new NPCShop() $offers;
    if(!shop.Entries.Select(e=>e.item.type).SequenceEqual(new[]{1,2,3,4,5,6})||!shop.Entries.Select(e=>e.item.shopCustomPrice).SequenceEqual(new[]{25000,25000,25000,15000,7500,7500}))throw new Exception("Shop order or price changed");
    checks++;
    foreach(bool evil in new[]{false,true})foreach(bool skel in new[]{false,true})foreach(bool hard in new[]{false,true}){
     NPC.downedBoss2=evil;NPC.downedBoss3=skel;Main.hardMode=hard;
     bool[] expected={skel,skel,hard,hard,true,hard};
     for(int i=0;i<expected.Length;i++){
      var e=shop.Entries[i];if((e.condition?.Predicate()??true)!=expected[i])throw new Exception("Wrong live original gate for item "+e.item.type);checks++;
     }
    }
   }
   return checks;
  }
 }
}
"@
Add-Type -TypeDefinition $fixture
$count=[BrewerCombatFixture.Test]::Run()
Write-Output "PASS $count production-extracted Brewer combat progression checks; original prices, native order, independent live evil/Skeletron/Hardmode state. Synthetic only."