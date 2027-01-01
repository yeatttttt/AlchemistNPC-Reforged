# Original combination shop registration and live progression; no game, optional API or network.
$ErrorActionPreference='Stop'
$root=Join-Path $PSScriptRoot '..'
$source=Get-Content -Raw -LiteralPath (Join-Path $root 'NPCs/YoungBrewer.cs')
$method=$source.IndexOf('public override void AddShops()')
$start=$source.IndexOf('ModLoader.TryGetMod("CalamityMod", out Mod Calamity);',$method)
$end=$source.IndexOf('shop.Register();',$start)
if($method -lt 0 -or $start -lt 0 -or $end -lt $start){throw 'Expected combination shop source missing'}
$body=$source.Substring($start,$end-$start+'shop.Register();'.Length)
$fixture=@"
using System;
using System.Collections.Generic;
using System.Linq;
namespace YoungBrewerCombinationFixture {
 public class VanTankCombination{} public class TankCombination{} public class BattleCombination{} public class RangerCombination{} public class MageCombination{} public class BuilderCombination{} public class ExplorerCombination{} public class SummonerCombination{} public class FishingCombination{} public class ThoriumCombination{} public class CalamityCombination{} public class UniversalCombination{}
 public class Player{public int anglerQuestsFinished;}public static class Main{public static bool hardMode;public static int myPlayer;public static Player[] player={new Player(),new Player()};}
 public static class NPC{public static bool downedMechBossAny,downedGolemBoss,downedMoonlord,downedBoss3,downedPlantBoss;}
 public class Condition{public Func<bool> Predicate;private Condition(Func<bool> p){Predicate=p;}public static readonly Condition DownedMechBossAny=new Condition(()=>NPC.downedMechBossAny),DownedGolem=new Condition(()=>NPC.downedGolemBoss);}
 public class Mod{public string Name;}
 public static class ModLoader{public static bool Thorium,Calamity;public static bool TryGetMod(string name,out Mod mod){bool found=name=="ThoriumMod"?Thorium:name=="CalamityMod"&&Calamity;mod=found?new Mod{Name=name}:null;return found;}}
 public class Item{public int Type,shopCustomPrice;public Item(int type){if(type<=0)throw new Exception("Unregistered/air item entered shop");Type=type;}}
 public class Row{public Item Item;public Func<bool> Available;}
 public class NPCShop{
  public static NPCShop Registered;public List<Row> Rows=new List<Row>();public NPCShop(int type,string name){if(name!="Combinations")throw new Exception("Wrong shop");}
  public NPCShop Add(Item item,Condition condition){Rows.Add(new Row{Item=item,Available=condition.Predicate});return this;}
  public NPCShop AddModItemToShop<T>(int price,Func<bool> predicate=null){Rows.Add(new Row{Item=new Item(Actual.ItemType<T>()){shopCustomPrice=price},Available=predicate??(()=>true)});return this;}
  public NPCShop AddModItemToShop(Mod mod,string name,int price,Func<bool> predicate){if(mod==null)return this;string[] names={"FrostCoatingItem","ToxicCoatingItem","GasContainer","AphrodisiacVial","PlasmaVial"};int index=Array.IndexOf(names,name);if(mod.Name!="ThoriumMod"||index<0)throw new Exception("Unexpected external row");Rows.Add(new Row{Item=new Item(101+index){shopCustomPrice=price},Available=predicate});return this;}
  public void Register(){Registered=this;}
 }
 public static class Actual{
  private static int Type=99; private static string Shop1="Combinations";
  public static bool ThoriumItem,CalamityItem;public static int ThoriumLookups,CalamityLookups;
  private static Type[] ids={typeof(VanTankCombination),typeof(TankCombination),typeof(BattleCombination),typeof(RangerCombination),typeof(MageCombination),typeof(BuilderCombination),typeof(ExplorerCombination),typeof(SummonerCombination),typeof(FishingCombination),typeof(ThoriumCombination),typeof(CalamityCombination),typeof(UniversalCombination)};
  public static int ItemType<T>(){int id=Array.IndexOf(ids,typeof(T))+1;if(id==10){ThoriumLookups++;if(!ModLoader.Thorium)throw new Exception("Absent Thorium item resolved");if(!ThoriumItem)return 0;}if(id==11){CalamityLookups++;if(!ModLoader.Calamity)throw new Exception("Absent Calamity item resolved");if(!CalamityItem)return 0;}return id;}
  public static NPCShop Register(){$body return NPCShop.Registered;}
 }
 public static class Test{
  private static void Assert(bool value,string label){if(!value)throw new Exception(label);}
  public static string Run(){int registrations=0,live=0,fishing=0;
   int[] prices={90000,160000,120000,75000,90000,35000,80000,30000,100000,300000,350000,500000};int[] extPrices={5000,2500,200,250,350};
   foreach(int thorium in new[]{0,1,2})foreach(int calamity in new[]{0,1,2}){
    ModLoader.Thorium=thorium>0;Actual.ThoriumItem=thorium==2;ModLoader.Calamity=calamity>0;Actual.CalamityItem=calamity==2;Actual.ThoriumLookups=Actual.CalamityLookups=0;
    var result=Actual.Register().Rows;var expected=Enumerable.Range(1,9).ToList();if(thorium==2)expected.Add(10);if(calamity==2)expected.Add(11);expected.Add(12);if(thorium>0)expected.AddRange(Enumerable.Range(101,5));
    Assert(result.Select(r=>r.Item.Type).SequenceEqual(expected),"Missing, duplicate, reordered, wrong or air shop row");
    foreach(var row in result)Assert(row.Item.shopCustomPrice==(row.Item.Type<=12?prices[row.Item.Type-1]:extPrices[row.Item.Type-101]),"Wrong original/adjacent price");
    Assert(Actual.ThoriumLookups==(thorium>0?1:0)&&Actual.CalamityLookups==(calamity>0?1:0),"Absent or unregistered item incorrectly resolved");registrations++;
    // Independent states and repeat return to earlier world; same registration remains live.
    foreach(int state in new[]{0,1,2,4,8,16,32,33,63,0}){
     Main.hardMode=(state&1)!=0;NPC.downedMechBossAny=(state&2)!=0;NPC.downedGolemBoss=(state&4)!=0;NPC.downedMoonlord=(state&8)!=0;NPC.downedBoss3=(state&16)!=0;NPC.downedPlantBoss=(state&32)!=0;
     Main.myPlayer=0;Main.player[0].anglerQuestsFinished=0;Main.player[1].anglerQuestsFinished=6;
     foreach(var row in result){bool expectedLive=row.Item.Type switch{2=>Main.hardMode,9=>false,10=>NPC.downedMechBossAny,11=>NPC.downedGolemBoss,12=>NPC.downedMoonlord,101=>NPC.downedBoss3,102=>NPC.downedBoss3,103=>Main.hardMode,104=>Main.hardMode,105=>Main.hardMode&&NPC.downedPlantBoss,_=>true};Assert(row.Available()==expectedLive,"Wrong live progression/adjacent gate");}live++;
    }
    foreach(int local in new[]{0,1})foreach(int quests in new[]{0,1,4,5,6}){
     Main.myPlayer=local;Main.player[local].anglerQuestsFinished=quests;Main.player[1-local].anglerQuestsFinished=quests>=5?0:6;
     Assert(result.Single(r=>r.Item.Type==9).Available()==(quests>=5),"Wrong live local-player fishing threshold");fishing++;
    }
   }
   return "registration="+registrations+" live="+live+" fishing="+fishing;
  }
 }
}
"@
Add-Type -TypeDefinition $fixture
$result=[YoungBrewerCombinationFixture.Test]::Run()
Write-Output "YOUNG_BREWER_COMBINATION_GATES_PASS $result; extracted native shop rows, optional absent/unregistered and unchanged neighbors; synthetic only"
