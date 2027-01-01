# Original 96065b Architect Shop6–10: IDs2650/2091/2043/2064/2103 have no Pumpking gate.
# Extract all five actual named native registrations; no engine/network.
$ErrorActionPreference='Stop'
$source=Get-Content -Raw -LiteralPath (Join-Path $PSScriptRoot '../NPCs/Architect.cs')
$shops=@('Candle','Lamp','Lantern','Chandelier','Candelabra')
$blocks=@()
foreach($name in $shops){
 $start=$source.IndexOf("shop = new NPCShop(Type, $name)")
 $end=$source.IndexOf('shop.Register();',[Math]::Max(0,$start))
 if($start-lt0-or$end-le$start){throw "Missing shop $name"}
 $blocks+=$source.Substring($start,$end-$start)
}
$registrations=$blocks -join "`n"
$fixture=@"
using System;
using System.Collections.Generic;
using System.Linq;
namespace ArchitectLightFixture {
 public static class State{public static bool Hardmode,Martians,Pumpking;}
 public class Condition{
  Func<bool> test;private Condition(Func<bool> p){test=p;}public bool Available()=>test();
  public static readonly Condition Hardmode=new Condition(()=>State.Hardmode),DownedMartians=new Condition(()=>State.Martians),DownedPumpking=new Condition(()=>State.Pumpking);
 }
 public class Item{public int Type,shopCustomPrice;public Item(int type){Type=type;}}
 public class Row{public Item Item;public Condition Gate;public bool Available()=>Gate==null||Gate.Available();}
 public class NPCShop{
  public static Dictionary<string,NPCShop> All=new Dictionary<string,NPCShop>();public List<Row> Rows=new List<Row>();
  public NPCShop(int type,string name){if(type!=17)throw new Exception("wrong NPC");All.Add(name,this);}
  public NPCShop Add(Item item,Condition gate=null){Rows.Add(new Row{Item=item,Gate=gate});return this;}
 }
 public static class Actual{public static int Type=17;public const string Candle="Candle",Lamp="Lamp",Lantern="Lantern",Chandelier="Chandelier",Candelabra="Candelabra";public static void Register(){NPCShop shop;$registrations}}
 public static class Test{
  static int checks;static void Check(bool success,string label){if(!success)throw new Exception(label);checks++;}
  public static int Run(){Actual.Register();
   var expected=new[]{("Candle",2650,500,30,105,new[]{2051,3890},new[]{2818}),("Lamp",2091,500,33,341,new[]{2088,3892},new[]{2819,2820}),("Lantern",2043,500,37,136,new[]{2039,3891},Array.Empty<int>()),("Chandelier",2064,1200,37,106,new[]{2061,3894},new[]{2813}),("Candelabra",2103,500,33,349,new[]{2099,3893},new[]{2825})};
   foreach(var spec in expected){
    var rows=NPCShop.All[spec.Item1].Rows;
    Check(rows.Count==spec.Item4&&rows.Select(x=>x.Item.Type).Distinct().Count()==rows.Count&&rows[0].Item.Type==spec.Item5,"exact unchanged shop identity/content");
    var target=rows.Single(x=>x.Item.Type==spec.Item2);
    Check(target.Item.shopCustomPrice==spec.Item3,"original light price");
    Check(target.Gate==null,"original unconditional light "+spec.Item2);
    foreach(bool hard in new[]{false,true})foreach(bool martians in new[]{false,true})foreach(bool pumpkin in new[]{false,true}){
      State.Hardmode=hard;State.Martians=martians;State.Pumpking=pumpkin;
      foreach(var row in rows){bool eligible=(!spec.Item6.Contains(row.Item.Type)||hard)&&(!spec.Item7.Contains(row.Item.Type)||martians);Check(row.Available()==eligible,"original live gate "+spec.Item1+"/"+row.Item.Type);}
    }
   }
   return checks;
  }
 }
}
"@
Add-Type -TypeDefinition $fixture -Language CSharp
$n=[ArchitectLightFixture.Test]::Run()
Write-Output "ARCHITECT_ORIGINAL_LIGHT_GATES_PASS checks=$n, five native shop registrations, no game"
