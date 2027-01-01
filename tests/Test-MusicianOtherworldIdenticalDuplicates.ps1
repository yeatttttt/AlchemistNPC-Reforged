# Modern Sh3 registration: native matrix found six exact same-item/price/gate duplicate rows.
# The separate Otherworld Plantera entry has two different gates and is not changed here.
$ErrorActionPreference='Stop'
$source=Get-Content -Raw -LiteralPath (Join-Path $PSScriptRoot '../NPCs/Musician.cs')
$start=$source.IndexOf('shop = new NPCShop(Type, Sh3)')
$end=$source.IndexOf('shop.Register();',[Math]::Max(0,$start))
if($start -lt 0 -or $end -le $start){throw 'Missing Sh3 registration'}
$registration=$source.Substring($start,$end-$start)
$fixture=@"
using System;
using System.Collections.Generic;
using System.Linq;
namespace MusicianOtherworldFixture {
 public static class State{public static bool Hardmode,Mechs,Plantera,Cultist,MoonLord;}
 public class Condition{
  Func<bool> test;public string Name;private Condition(string n,Func<bool> p){Name=n;test=p;}public bool Available()=>test();
  public static readonly Condition Hardmode=new Condition("Hardmode",()=>State.Hardmode),DownedMechBossAny=new Condition("Mechs",()=>State.Mechs),DownedPlantera=new Condition("Plantera",()=>State.Plantera),DownedCultist=new Condition("Cultist",()=>State.Cultist),DownedMoonLord=new Condition("MoonLord",()=>State.MoonLord);
 }
 public class Item{public int Type,shopCustomPrice;public Item(int type){Type=type;}}
 public class Row{public Item Item;public Condition Gate;public bool Available()=>Gate==null||Gate.Available();}
 public class NPCShop{
  public static NPCShop Sh3;public List<Row> Rows=new List<Row>();
  public NPCShop(int type,string name){if(type!=17||name!="Sh3")throw new Exception("wrong named shop");Sh3=this;}
  public NPCShop Add(Item item,Condition gate=null){Rows.Add(new Row{Item=item,Gate=gate});return this;}
 }
 public static class Actual{public static int Type=17;public const string Sh3="Sh3";public static void Register(){NPCShop shop;$registration}}
 public static class Test {
  static void Require(bool good,string why){if(!good)throw new Exception(why);}
  public static int Run(){Actual.Register();var rows=NPCShop.Sh3.Rows;
   int[] expected={5015,5016,5014,5017,5018,5019,5020,5021,5022,5023,5024,5025,5026,5027,5028,5038,5040,5029,5030,5031,5033,5032,5034,5039,5037,5035,5036,5037};
   Require(rows.Select(r=>r.Item.Type).SequenceEqual(expected),"Sh3 exact stock order with only six identical repeats removed");
   Require(rows.All(r=>r.Item.shopCustomPrice==100000),"all original current price rows unchanged");
   var plantera=rows.Where(r=>r.Item.Type==5037).Select(r=>r.Gate.Name).ToArray();
   Require(plantera.SequenceEqual(new[]{"Plantera","Hardmode"}),"ambiguous distinct Plantera predicates untouched");
   foreach(var row in rows){string gate=row.Item.Type==5032?"Mechs":row.Item.Type==5035?"Cultist":row.Item.Type==5036?"MoonLord":row.Item.Type==5037?row.Gate.Name:"Hardmode";Require(row.Gate.Name==gate,"exact neighboring gate");}
   int[] repeated={5016,5017,5018,5019,5020,5021};
   foreach(bool hard in new[]{false,true}){
    State.Hardmode=hard;
    foreach(int id in repeated){Require(rows.Count(r=>r.Item.Type==id&&r.Available())==(hard?1:0),"one exact eligible row per duplicate item");}
   }return 2;
  }
 }
}
"@
Add-Type -TypeDefinition $fixture -Language CSharp
$count=[MusicianOtherworldFixture.Test]::Run()
Write-Output "MUSICIAN_SH3_IDENTICAL_ROWS_PASS $count targeted Hardmode states, exact stock order, price and untouched distinct Plantera predicates; synthetic only"
