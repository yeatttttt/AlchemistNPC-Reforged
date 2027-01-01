# Original Jeweler life-upgrade shop gates. Extract actual rows; no game/network connection.
$ErrorActionPreference='Stop'
$root=Join-Path $PSScriptRoot '..'
$source=Get-Content -Raw -LiteralPath (Join-Path $root 'NPCs/Jeweler.cs')
$matches=[regex]::Matches($source,'(?m)^\s*(\.Add\(new Item\(ItemID\.(?:BandofStarpower|BandofRegeneration|LifeCrystal|LifeFruit|Ruby|Diamond)\)\s*\{[^}]+\},[^\r\n]+\))')
if($matches.Count-ne 6){throw 'Expected six exact adjacent native shop entries'}
$entries=($matches|ForEach-Object {$_.Groups[1].Value}) -join "`n"
$fixture=@"
using System;
using System.Collections.Generic;
using System.Linq;
namespace JewelerLifeProgressionFixture {
 public static class ItemID{public const int BandofStarpower=1,BandofRegeneration=2,LifeCrystal=3,LifeFruit=4,Ruby=5,Diamond=6;}
 public static class State{public static bool Evil,Plantera,Golem,Skeletron;public static int NetMode;}
 // Pinned tML v2026.10.3.1 Condition.cs semantics, evaluated at shop opening (0=SP,1=client,2=server).
 public class Condition{private Func<bool> test;private Condition(Func<bool> test){this.test=test;}public bool IsMet()=>test();
  public static readonly Condition DownedEowOrBoc=new Condition(()=>State.Evil),DownedPlantera=new Condition(()=>State.Plantera),DownedGolem=new Condition(()=>State.Golem),DownedSkeletron=new Condition(()=>State.Skeletron),Multiplayer=new Condition(()=>State.NetMode!=0);}
 public class Item{public int Type,shopCustomPrice;public Item(int type){Type=type;}}
 public class Row{public Item Item;public Condition[] Conditions;public bool Available()=>Conditions.All(c=>c.IsMet());}
 public class NPCShop{public List<Row> Rows=new List<Row>();public NPCShop Add(Item item,params Condition[] conditions){Rows.Add(new Row{Item=item,Conditions=conditions});return this;}}
 public static class Actual{public static NPCShop Register(){var shop=new NPCShop();shop$entries;return shop;}}
 public static class Test{
  public static int Run(){State.NetMode=0;var rows=Actual.Register().Rows;int cases=0;
   int[] prices={30000,50000,100000,200000,7500,7500};int[] conditions={1,1,2,3,1,1};
   if(rows.Count!=6)throw new Exception("Wrong row count");
   for(int i=0;i<6;i++)if(rows[i].Item.Type!=i+1||rows[i].Item.shopCustomPrice!=prices[i]||rows[i].Conditions.Length!=conditions[i])throw new Exception("Changed price/order/gate count");
   foreach(int mode in new[]{0,1,2})foreach(bool evil in new[]{false,true})foreach(bool plantera in new[]{false,true})foreach(bool golem in new[]{false,true})foreach(bool skeletron in new[]{false,true}){
    State.NetMode=mode;State.Evil=evil;State.Plantera=plantera;State.Golem=golem;State.Skeletron=skeletron;
    bool multiplayer=mode==1||mode==2;
    bool[] expected={evil,evil,evil&&multiplayer,evil&&multiplayer&&golem,skeletron,skeletron};
    if(!rows.Select(r=>r.Available()).SequenceEqual(expected))throw new Exception("Wrong live original progression or neighboring availability");cases++;
   }return cases;
  }
 }
}
"@
Add-Type -TypeDefinition $fixture
$count=[JewelerLifeProgressionFixture.Test]::Run()
Write-Output "JEWELER_LIFE_PROGRESSION_PASS states=$count, exact six adjacent shop tuples, original SP/client/server and evil/Golem gates, synthetic only"
