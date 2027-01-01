# Original 96065b Architect Filler only: Crimstone 2, Cobweb 30, Hive 10 after Queen Bee.
$ErrorActionPreference='Stop'
$source=Get-Content -Raw -LiteralPath (Join-Path $PSScriptRoot '../NPCs/Architect.cs')
$start=$source.IndexOf('var shop = new NPCShop(Type, Filler)')
$end=$source.IndexOf('shop.Register();',[Math]::Max(0,$start))
if($start -lt 0 -or $end -le $start){throw 'Missing Filler registration'}
$registration=$source.Substring($start,$end-$start)
$names=@([regex]::Matches($registration,'ItemID\.([A-Za-z0-9_]+)')|ForEach-Object {$_.Groups[1].Value}|Sort-Object -Unique)
# Named mock IDs preserve exact identity without assuming numeric Terraria IDs.
if('Cobweb' -cnotin $names){$names+= 'Cobweb'}
$constants=(@(for($i=0;$i -lt $names.Count;$i++){"public const int $($names[$i])=$($i+1);"}) -join ' ')
$fixture=@"
using System;
using System.Collections.Generic;
using System.Linq;
namespace ArchitectFillerFixture {
 public static class ItemID{$constants}
 public static class State{public static bool QueenBee,Hardmode,Evil,Pumpking,Goblin;}
 public class Condition{
  Func<bool> test;private Condition(Func<bool> p){test=p;}public bool Available()=>test();
  public static readonly Condition DownedQueenBee=new Condition(()=>State.QueenBee),Hardmode=new Condition(()=>State.Hardmode),DownedEowOrBoc=new Condition(()=>State.Evil),DownedPumpking=new Condition(()=>State.Pumpking),DownedGoblinArmy=new Condition(()=>State.Goblin);
 }
 public class Item{public int Type;public int? shopCustomPrice;public Item(int type){Type=type;}}
 public class Row{public Item Item;public Condition Gate;public bool Available()=>Gate==null||Gate.Available();}
 public class NPCShop{
  public static NPCShop Filler;public List<Row> Rows=new List<Row>();
  public NPCShop(int type,string name){if(type!=17||name!="Filler")throw new Exception("wrong named shop");Filler=this;}
  public NPCShop Add(Item item,Condition gate=null){Rows.Add(new Row{Item=item,Gate=gate});return this;}
  public NPCShop AddModItemToShop(object mod,string name,int price,Condition gate=null){if(mod!=null)throw new Exception("unexpected optional mod");return this;}
 }
 public static class Actual{public static int Type=17;public const string Filler="Filler";public static object ThoriumMod;public static void Register(){$registration}}
 public static class Test{
  static void Require(bool good,string why){if(!good)throw new Exception(why);}
  public static int Run(){Actual.Register();var rows=NPCShop.Filler.Rows;
   var ids=new[]{ItemID.EbonstoneBlock,ItemID.CrimstoneBlock,ItemID.Cobweb,ItemID.Hive,ItemID.SandBlock};
   var index=rows.FindIndex(r=>r.Item.Type==ids[0]);Require(index>=0&&rows.Skip(index).Take(5).Select(r=>r.Item.Type).SequenceEqual(ids),"original Filler neighbor order/Cobweb");
   Require(rows.Select(r=>r.Item.Type).Distinct().Count()==rows.Count,"duplicate Filler row");
   Require(rows.Single(r=>r.Item.Type==ItemID.CrimstoneBlock).Item.shopCustomPrice==2&&rows.Single(r=>r.Item.Type==ItemID.Cobweb).Item.shopCustomPrice==30&&rows.Single(r=>r.Item.Type==ItemID.Hive).Item.shopCustomPrice==10,"original prices");
   foreach(bool queen in new[]{false,true}){
    State.QueenBee=queen;Require(rows.Single(r=>r.Item.Type==ItemID.CrimstoneBlock).Available()&&rows.Single(r=>r.Item.Type==ItemID.Cobweb).Available()&&rows.Single(r=>r.Item.Type==ItemID.Hive).Available()==queen,"QueenBee must gate only Hive, not Cobweb or Crimstone");
   }return 2;
  }
 }
}
"@
Add-Type -TypeDefinition $fixture -Language CSharp
$count=[ArchitectFillerFixture.Test]::Run()
Write-Output "ARCHITECT_FILLER_PASS $count targeted progression states, original stock order and prices; synthetic only"
