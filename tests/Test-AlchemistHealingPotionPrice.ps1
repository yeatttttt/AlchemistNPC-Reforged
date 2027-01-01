# Original healing potion progression and listed prices (VVV101 96065b4 NPCs/Alchemist.cs:532-554).
# Production-extracted registration, no game, saves, network, or optional mod execution.
$ErrorActionPreference='Stop'
$root=Join-Path $PSScriptRoot '..'
$src=Get-Content -Raw -LiteralPath (Join-Path $root 'NPCs/Alchemist.cs')
$start=$src.IndexOf('var shop = new NPCShop(Type, BaseShop)')
$end=$src.IndexOf('shop.Register();',[Math]::Max(0,$start))
if($start -lt 0 -or $end -le $start){throw 'BaseShop not found'}
$base=$src.Substring($start,$end-$start) -replace '(?s)/\*.*?\*/','' -replace '(?m)//.*$',''
$entries=[regex]::Match($base,'(?s)\.Add\(new Item\(ItemID\.LesserHealingPotion\).*?(?=\.AddModItemToShop\(Calamity, "SupremeHealingPotion")').Value
if(!$entries){throw 'Original healing progression order missing'}
foreach($name in @('LesserHealingPotion','HealingPotion','GreaterHealingPotion','SuperHealingPotion')) {
    if([regex]::Matches($base,('new Item\(ItemID\.'+$name+'\)')).Count -ne 1){throw "Duplicate/missing $name"}
}
$fixture=@"
using System;
using System.Linq;
using System.Collections.Generic;
namespace AlchemistHealingPriceFixture {
 public static class Progress {public static bool EvilBoss, Hardmode, MoonLord;}
 public static class ItemID {public const int LesserHealingPotion=1,HealingPotion=2,GreaterHealingPotion=3,SuperHealingPotion=4;}
 public class Item {public int type,shopCustomPrice;public Item(int type){this.type=type;}}
 public class Condition {
  public Func<bool> Predicate; public Condition(Func<bool> p){Predicate=p;}
  public static readonly Condition DownedEowOrBoc=new Condition(()=>Progress.EvilBoss), Hardmode=new Condition(()=>Progress.Hardmode), DownedMoonLord=new Condition(()=>Progress.MoonLord);
 }
 public class NPCShop {
  public List<(Item item,Condition[] conditions)> Entries=new List<(Item,Condition[])>();
  public NPCShop Add(Item item,params Condition[] conditions){Entries.Add((item,conditions));return this;}
 }
 public static class Test {
  public static int Run(){
   int checks=0;
   foreach(bool initial in new[]{false,true}){
    Progress.EvilBoss=Progress.Hardmode=Progress.MoonLord=initial;
    var shop=new NPCShop() $entries;
    if(!shop.Entries.Select(e=>e.item.type).SequenceEqual(new[]{1,2,3,4}))throw new Exception("Wrong legacy order");checks++;
    if(!shop.Entries.Select(e=>e.item.shopCustomPrice).SequenceEqual(new[]{1000,2500,10000,25000}))throw new Exception("Wrong legacy healing price");checks++;
    foreach(bool evil in new[]{false,true,false})foreach(bool hardmode in new[]{false,true})foreach(bool moon in new[]{false,true}){
      Progress.EvilBoss=evil;Progress.Hardmode=hardmode;Progress.MoonLord=moon;
      bool[] expected={true,evil,hardmode,moon};
      for(int i=0;i<4;i++){if(shop.Entries[i].conditions.All(c=>c.Predicate())!=expected[i])throw new Exception("Changed healing unlock predicate");checks++;}
    }
   }
   return checks;
  }
 }
}
"@
Add-Type -TypeDefinition $fixture
$count=[AlchemistHealingPriceFixture.Test]::Run()
Write-Output "PASS $count production-extracted vanilla Alchemist healing potion registration/price/gate checks; synthetic only."
