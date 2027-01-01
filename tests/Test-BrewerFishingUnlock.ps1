# Original Brewer Shop1 fishing trio requires five Angler quests. Extract actual native registration.
# No game, saves, network, or optional mod execution.
$ErrorActionPreference='Stop'
$root=Join-Path $PSScriptRoot '..'
$source=Get-Content -Raw -LiteralPath (Join-Path $root 'NPCs/Brewer.cs')
$start=$source.IndexOf('var shop = new NPCShop(Type, SHOP_1)')
$end=$source.IndexOf('shop.Register();',[Math]::Max(0,$start))
if($start -lt 0 -or $end -le $start){throw 'Missing vanilla Brewer shop'}
$base=$source.Substring($start,$end-$start)
$trio=[regex]::Match($base,'(?s)\.Add\(new Item\(ItemID\.FishingPotion\).*?(?=\.Add\(new Item\(ItemID\.GenderChangePotion\))').Value
if(!$trio){throw 'Original trio registration/order missing'}
foreach($name in @('FishingPotion','SonarPotion','CratePotion')){
    if([regex]::Matches($source,('new Item\(ItemID\.'+$name+'\)')).Count -ne 1){throw "Duplicate/missing $name"}
}
$fixture=@"
using System;
using System.Linq;
using System.Collections.Generic;
namespace BrewerFishingFixture {
 public class Player {public int anglerQuestsFinished;}
 public static class Main {public static int myPlayer;public static Player[] player={new Player(),new Player()};}
 public static class ItemID {public const int FishingPotion=1,SonarPotion=2,CratePotion=3;}
 public class Item {public int type,shopCustomPrice;public Item(int t){type=t;}}
 public class Condition {public Func<bool> Predicate;public Condition(string _,Func<bool> predicate){Predicate=predicate;}}
 public class NPCShop {
  public List<(Item item,Condition condition)> Entries=new List<(Item,Condition)>();
  public NPCShop Add(Item item,Condition condition){Entries.Add((item,condition));return this;}
 }
 public static class Test {
  public static int Run(){
   int checks=0;
   foreach(int initial in new[]{0,5}){
    Main.myPlayer=0;Main.player[0].anglerQuestsFinished=initial;
    var shop=new NPCShop() $trio;
    if(!shop.Entries.Select(e=>e.item.type).SequenceEqual(new[]{1,2,3})||shop.Entries.Any(e=>e.item.shopCustomPrice!=10000))throw new Exception("Wrong legacy trio order or price");
    checks++;
    foreach(int local in new[]{0,1})foreach(int quests in new[]{0,1,4,5,6,0}){
     Main.myPlayer=local; Main.player[local].anglerQuestsFinished=quests;
     Main.player[1-local].anglerQuestsFinished=quests<5?6:0;
     foreach(var entry in shop.Entries){if(entry.condition.Predicate()!=(quests>=5))throw new Exception("Wrong live local Angler quest gate");checks++;}
    }
   }
   return checks;
  }
 }
}
"@
Add-Type -TypeDefinition $fixture
$count=[BrewerFishingFixture.Test]::Run()
Write-Output "PASS $count production-extracted Brewer fishing progression checks; original prices/order, live local-player threshold five. Synthetic only."