# Production-extracted native Operator shop registration and clone-on-open contract.
# No engine startup, saves, purchases or network.
$ErrorActionPreference='Stop'
$s=Get-Content -Raw -LiteralPath (Join-Path $PSScriptRoot '../NPCs/Operator.cs')
$a=$s.IndexOf('private static bool TryGetLegacyBossBagPrice')
$b=$s.IndexOf('private static bool TryResolveLegacyOptionalBag',$a)
if($a -lt 0 -or $b -le $a){throw 'Missing exact native entry helper'}
$helpers=$s.Substring($a,$b-$a)
$a=$s.IndexOf('shop = new NPCShop(Type, VanillaBagsShop)')
$b=$s.IndexOf('shop.Register();',$a)
if($a -lt 0 -or $b -le $a){throw 'Missing native vanilla bags shop registration'}
$shop=$s.Substring($a,$b-$a)
if([regex]::Matches($shop,'\.Add\(CreateLegacyBossBagOffer\(').Count -ne 15){throw 'Expected all 15 shared legacy bag entries exactly once'}
$fixture=@"
using System;
using System.Collections.Generic;
using System.Linq;
namespace LegacyVanillaBagPriceFixture {
 public class NPC {
  public static bool downedBoss3,downedMechBoss1,downedMechBoss2,downedMechBoss3,downedPlantBoss,downedGolemBoss,downedFishron,downedMoonlord,downedDeerclops,downedQueenSlime,downedEmpressOfLight;
  public static bool downedMechBossAny=>downedMechBoss1||downedMechBoss2||downedMechBoss3;
 }
 public static class Main {public static bool expertMode,hardMode;}
 public static class DD2Event {public static bool DownedInvasionT1,DownedInvasionT2,DownedInvasionT3;}
 public static class ItemID {
  public const int KingSlimeBossBag=1,EyeOfCthulhuBossBag=2,EaterOfWorldsBossBag=3,BrainOfCthulhuBossBag=4,QueenBeeBossBag=5,SkeletronBossBag=6,WallOfFleshBossBag=7,DestroyerBossBag=8,TwinsBossBag=9,SkeletronPrimeBossBag=10,PlanteraBossBag=11,GolemBossBag=12,BossBagBetsy=13,FishronBossBag=14,MoonLordBossBag=15,DeerclopsBossBag=16,QueenSlimeBossBag=17,FairyQueenBossBag=18;
 }
 public class Item {
  public int type,shopSpecialCurrency=-1; public int? shopCustomPrice;
  public Item(int t){type=t;}
  public Item Clone()=>new Item(type){shopSpecialCurrency=shopSpecialCurrency,shopCustomPrice=shopCustomPrice};
  public void TurnToAir(){type=0;shopCustomPrice=null;shopSpecialCurrency=-1;}
 }
 public class Condition { public Func<bool> Predicate; public Condition(string _,Func<bool> p){Predicate=p;} }
 public class NPCShop {
  public readonly List<Entry> Entries=new List<Entry>();
  public readonly List<(string name,int price,Func<bool> gate)> Optional=new List<(string,int,Func<bool>)>();
  public NPCShop(int type,string name){}
  public NPCShop Add(Entry entry){Entries.Add(entry);return this;}
  public NPCShop Add(Item item,Condition condition)=>Add(new Entry(item,condition));
  public NPCShop AddModItemToShop(object mod,string name,int price,Func<bool> gate){Optional.Add((name,price,gate));return this;}
  public class Entry {
   public Item Item; public Condition Condition;
   public Action<Item,NPC> Callback;
   public Entry(Item i,Condition g){Item=i;Condition=g;}
   public Entry AddShopOpenedCallback(Action<Item,NPC> cb){Callback=cb;return this;}
   public Item Open(){if(!Condition.Predicate())return null;var clone=Item.Clone();Callback?.Invoke(clone,new NPC());return clone;}
  }
 }
 namespace Items.Notes {public class InformatingNote{}}
 public static class ModContent {public static int ItemType<T>()=>19;}
 public class ModConfiguration {public bool CoinsDrop;}
 public static class AlchemistNPCRebornAgain {
  public static ModConfiguration modConfiguration;
  public static int ReversivityCoinTier1ID=17,ReversivityCoinTier2ID=23,ReversivityCoinTier3ID=41,ReversivityCoinTier4ID=52,ReversivityCoinTier5ID=65,ReversivityCoinTier6ID=79;
 }
 public class ReversivityCoinTier1Data:Terraria.GameContent.UI.CustomCurrencySystem{}
 public class ReversivityCoinTier2Data:Terraria.GameContent.UI.CustomCurrencySystem{}
 public class ReversivityCoinTier3Data:Terraria.GameContent.UI.CustomCurrencySystem{}
 public class ReversivityCoinTier4Data:Terraria.GameContent.UI.CustomCurrencySystem{}
 public class ReversivityCoinTier5Data:Terraria.GameContent.UI.CustomCurrencySystem{}
 public class ReversivityCoinTier6Data:Terraria.GameContent.UI.CustomCurrencySystem{}
 public static class Actual {
  public static int Type=100;public static string VanillaBagsShop="VanillaBags";public static object ThoriumMod=new object();
  $helpers
  public static NPCShop Register(){NPCShop shop;$shop return shop;}
 }
 public static class Test {
  [Flags] enum Progress {
   None=0,Skeletron=1,Hardmode=2,Mech1=4,Mech2=8,Mech3=16,Plantera=32,Golem=64,Betsy=128,Fishron=256,MoonLord=512,
   All=1023
  }
  static int checks;
  static void Assert(bool ok,string label){if(!ok)throw new Exception(label);checks++;}
  static void Config(bool? setting)=>AlchemistNPCRebornAgain.modConfiguration=setting.HasValue?new ModConfiguration{CoinsDrop=setting.Value}:null;
  static bool Has(Progress p,Progress required)=>(p&required)==required;
  static void State(Progress p,bool expert){
   Main.expertMode=expert;Main.hardMode=Has(p,Progress.Hardmode);
   NPC.downedBoss3=Has(p,Progress.Skeletron);NPC.downedMechBoss1=Has(p,Progress.Mech1);NPC.downedMechBoss2=Has(p,Progress.Mech2);NPC.downedMechBoss3=Has(p,Progress.Mech3);
   NPC.downedPlantBoss=Has(p,Progress.Plantera);NPC.downedGolemBoss=Has(p,Progress.Golem);DD2Event.DownedInvasionT3=Has(p,Progress.Betsy);NPC.downedFishron=Has(p,Progress.Fishron);NPC.downedMoonlord=Has(p,Progress.MoonLord);
  }
  static void ItemPrice(Item item,int id,int expectedPrice,int expectedCurrency,string label){
   Assert(item!=null&&item.type==id&&item.shopCustomPrice==expectedPrice&&item.shopSpecialCurrency==expectedCurrency,label);
  }
  public static string Run(){
   var currencies=Terraria.GameContent.UI.CustomCurrencyManager.Currencies;
   var ids=new[]{0,17,23,41,52};
   var systems=new Terraria.GameContent.UI.CustomCurrencySystem[]{null,new ReversivityCoinTier1Data(),new ReversivityCoinTier2Data(),new ReversivityCoinTier3Data(),new ReversivityCoinTier4Data()};
   for(int tier=1;tier<=4;tier++)currencies[ids[tier]]=systems[tier];
   var expected=new (int id,int tier,int coins,int cash,Progress required,bool expert)[]{
    (ItemID.KingSlimeBossBag,1,5,250000,Progress.Skeletron,true),
    (ItemID.EyeOfCthulhuBossBag,1,10,350000,Progress.Skeletron,true),
    (ItemID.EaterOfWorldsBossBag,1,15,500000,Progress.Skeletron,true),
    (ItemID.BrainOfCthulhuBossBag,1,15,500000,Progress.Skeletron,true),
    (ItemID.QueenBeeBossBag,1,20,750000,Progress.Skeletron,true),
    (ItemID.SkeletronBossBag,1,30,1000000,Progress.Skeletron,true),
    (ItemID.WallOfFleshBossBag,2,10,1500000,Progress.Hardmode,true),
    (ItemID.DestroyerBossBag,3,10,2000000,Progress.Mech1|Progress.Mech2|Progress.Mech3,true),
    (ItemID.TwinsBossBag,3,10,2000000,Progress.Mech1|Progress.Mech2|Progress.Mech3,true),
    (ItemID.SkeletronPrimeBossBag,3,10,2000000,Progress.Mech1|Progress.Mech2|Progress.Mech3,true),
    (ItemID.PlanteraBossBag,3,15,2500000,Progress.Plantera,true),
    (ItemID.GolemBossBag,4,5,3000000,Progress.Golem,true),
    (ItemID.BossBagBetsy,4,10,3500000,Progress.Golem|Progress.Betsy,false),
    (ItemID.FishronBossBag,4,10,3500000,Progress.Fishron,true),
    (ItemID.MoonLordBossBag,4,20,4000000,Progress.MoonLord,true)
   };
   var shop=Actual.Register();
   Assert(shop.Entries.Count==19&&shop.Entries.Select(e=>e.Item.type).Distinct().Count()==19,"15 legacy, 3 modern, note; no duplicates");
   Assert(shop.Entries.Count(e=>e.Callback!=null)==15,"only shared rows have currency callbacks");
   Assert(shop.Optional.Count==2&&shop.Optional[0].name=="DarkMageBag"&&shop.Optional[0].price==1000000&&shop.Optional[1].name=="OgreBag"&&shop.Optional[1].price==1000000,"optional rows unchanged");
   var states=new[]{Progress.None,Progress.Skeletron,Progress.Hardmode,Progress.Mech1,Progress.Mech1|Progress.Mech2,Progress.Mech2|Progress.Mech3,Progress.Mech1|Progress.Mech3,Progress.Mech1|Progress.Mech2|Progress.Mech3,Progress.Plantera,Progress.Golem,Progress.Betsy,Progress.Golem|Progress.Betsy,Progress.Fishron,Progress.MoonLord,Progress.All};
   foreach(var row in expected){
    var entry=shop.Entries.Single(e=>e.Item.type==row.id);
    foreach(bool? setting in new bool?[]{null,false,true})foreach(bool expert in new[]{false,true})foreach(var state in states){
     Config(setting);State(state,expert);
     var item=entry.Open();
     if(!setting.HasValue||!Has(state,row.required)||(row.expert&&!expert))Assert(item==null,"not eligible item "+row.id);
     else ItemPrice(item,row.id,setting.Value?row.coins:row.cash,setting.Value?ids[row.tier]:-1,"legacy exact offer "+row.id);
    }
    State(Progress.All,true);Config(true);var first=entry.Open();ItemPrice(first,row.id,row.coins,ids[row.tier],"coin offer");
    Config(false);ItemPrice(entry.Open(),row.id,row.cash,-1,"cash on reopen");ItemPrice(first,row.id,row.coins,ids[row.tier],"previous clone unchanged");
    Config(true);ItemPrice(entry.Open(),row.id,row.coins,ids[row.tier],"coin on reopen");ItemPrice(entry.Item,row.id,row.cash,-1,"template unchanged");
    currencies.Remove(ids[row.tier]);Assert(entry.Open()==null,"missing currency no cash fallback");
    currencies[ids[row.tier]]=systems[(row.tier%4)+1];Assert(entry.Open()==null,"wrong currency type blocked");
    Config(false);ItemPrice(entry.Open(),row.id,row.cash,-1,"cash independent of currency registry");
    Config(true);currencies[ids[row.tier]]=systems[row.tier];Assert(entry.Condition.Predicate(),"registered currency eligible");
    currencies.Remove(ids[row.tier]);var stale=entry.Item.Clone();entry.Callback(stale,new NPC());Assert(stale.type==0,"currency lost after condition");
    currencies[ids[row.tier]]=systems[row.tier];Assert(entry.Condition.Predicate(),"config eligible");Config(null);stale=entry.Item.Clone();entry.Callback(stale,new NPC());Assert(stale.type==0,"config lost after condition");
   }
   // The three postlegacy entries and the pre-Skeletron note retain the current port behavior.
   State(Progress.None,true);Config(null);ItemPrice(shop.Entries.Single(e=>e.Item.type==19).Open(),19,30000,-1,"information note regardless config");
   State(Progress.Skeletron,true);NPC.downedDeerclops=true;NPC.downedQueenSlime=true;NPC.downedEmpressOfLight=true;
   ItemPrice(shop.Entries.Single(e=>e.Item.type==16).Open(),16,1500000,-1,"Deerclops unchanged");
   ItemPrice(shop.Entries.Single(e=>e.Item.type==17).Open(),17,1500000,-1,"Queen Slime unchanged");
   ItemPrice(shop.Entries.Single(e=>e.Item.type==18).Open(),18,2500000,-1,"Empress unchanged");
   Assert(shop.Entries.Single(e=>e.Item.type==19).Open()==null,"note ends after Skeletron");
   return "OPERATOR_LEGACY_VANILLA_BAG_PRICES_PASS rows=15 checks="+checks+" exact dual currencies/gates, no duplicate; mocked native registry";
  }
 }
}
namespace Terraria.GameContent.UI {
 public class CustomCurrencySystem{}
 public static class CustomCurrencyManager {
  public static Dictionary<int,CustomCurrencySystem> Currencies=new Dictionary<int,CustomCurrencySystem>();
  public static bool TryGetCurrencySystem(int id,out CustomCurrencySystem system)=>Currencies.TryGetValue(id,out system);
 }
}
"@
Add-Type -TypeDefinition $fixture -Language CSharp
[LegacyVanillaBagPriceFixture.Test]::Run()
